# Container Security Scanning Pipeline

An original reference pipeline that builds a small container image, scans it with Trivy, produces an SBOM, and blocks releases with critical vulnerabilities.

## Local checks

```bash
bash scripts/verify-sbom.sh
```

## CI behavior

The GitHub Actions workflow runs on pull requests and pushes, builds the image, scans its archive using digest-pinned Trivy 0.76.2, and uploads a CycloneDX SBOM artifact. A separate workflow generates Syft JSON, digest evidence and a detached disposable-key signature. Neither job mounts the Docker socket in the scanner, publishes the image, or weakens the high/critical vulnerability gate. The unresolvable legacy Trivy action was replaced with the official scanner container.

## Design choices

- Non-root image user
- Alpine base, Trivy and Syft scanners pinned by digest; only the Python runtime is installed (no pip or build toolchain)
- Health endpoint for runtime checks
- Vulnerability gate for high and critical findings

Security results should be triaged, not blindly ignored. False positives must be documented with an expiry date.

## Verified results — 30 November 2026

The initial Debian-based runtime failed the strict Trivy gate. The revised minimal Alpine runtime installs the standard-library runtime without the unnecessary Python package-management toolchain and updates OS packages during the build. On ARM64, Syft v1.57.2 catalogued 34 packages (down from 95), independently verified the archive platform configuration and artifact digests, and rejected a deliberately mismatched digest. The non-root runtime returned the expected health response with an isolated network, read-only filesystem and all capabilities dropped. Trivy 0.76.2 with its downloaded vulnerability database reported zero high or critical findings and exited successfully without ignoring unfixed findings or using exceptions. Package totals and findings can vary by architecture, build date and database version; OS package repositories are mutable. The evidence is unsigned, not a trusted SLSA attestation or a timeless proof of zero vulnerabilities.

## Detached release signature and verification

```bash
evidence=$(mktemp -d)
bash scripts/verify-sbom.sh "$evidence"
bash scripts/verify-signing.sh "$evidence"
bash scripts/verify-release.sh "$evidence" "$evidence/lab-public.pem"
```

The signing fixture creates a temporary ECDSA P-256 private key under restrictive permissions, signs the exact evidence JSON with SHA-256, and removes the private key on exit. The verifier requires an explicitly supplied trusted public key, verifies the detached signature first, and independently rehashes the image archive and SBOM. The CI artifact contains only evidence, signature and the disposable public key; the private key and archive are not uploaded. For a real release, obtain the public key through an independent authenticated channel and manage signing keys and verification policy separately. A public key supplied alongside a release is not itself a trust anchor.

Verified 30 November 2026: fresh local SBOM inventory (34 packages), isolated non-root health response, successful signature and digest verification, and four negative cases: unrelated public key, modified evidence, altered SBOM and substituted image archive. This demonstrates a local cryptographic gate, not an authenticated builder identity, production key custody, transparency log or SLSA provenance level.

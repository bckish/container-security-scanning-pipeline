# Container Security Scanning Pipeline

An original reference pipeline that builds a small container image, scans it with Trivy, produces an SBOM, and blocks releases with critical vulnerabilities.

## Local checks

```bash
bash scripts/verify-sbom.sh
```

## CI behavior

The original GitHub Actions workflow runs on pull requests and pushes, builds the image, scans it with Trivy, and uploads a CycloneDX SBOM artifact. A separate workflow generates Syft JSON and unsigned digest evidence from a local Docker image archive without mounting the Docker socket. The archive is not uploaded or published. The original vulnerability gate remains unchanged.

## Design choices

- Non-root image user
- Base image and Syft scanner pinned by digest
- Health endpoint for runtime checks
- Vulnerability gate for high and critical findings

Security results should be triaged, not blindly ignored. False positives must be documented with an expiry date.

## Verified results — 30 November 2026

Syft v1.57.2 catalogued 95 packages in the ARM64 local image archive. The test independently hashes the archive platform configuration and compares it with the SBOM image identifier, verifies both artifact digests, and rejects a deliberately mismatched digest. The non-root runtime returned the expected health response with an isolated network, read-only filesystem and all capabilities dropped. Package totals can vary by architecture. The evidence is unsigned and is not a trusted SLSA attestation or proof of zero vulnerabilities. The separate Trivy gate requires its vulnerability database; no local Trivy result is claimed here.

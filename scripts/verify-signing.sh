#!/usr/bin/env bash
# A disposable trust fixture. Never reuse its private key for a real release.
set -euo pipefail
[[ $# == 1 ]] || { echo 'Usage: verify-signing.sh EVIDENCE_DIRECTORY' >&2; exit 2; }
root=$(cd "$(dirname "$0")" && pwd)
out=$(cd "$1" && pwd)
[[ ! -e "$out/provenance.sig" && ! -e "$out/lab-public.pem" ]]
umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$tmp/private.pem"
openssl pkey -in "$tmp/private.pem" -pubout -out "$out/lab-public.pem"
openssl dgst -sha256 -sign "$tmp/private.pem" -out "$out/provenance.sig" "$out/provenance.json"
bash "$root/verify-release.sh" "$out" "$out/lab-public.pem"
reject(){ if bash "$root/verify-release.sh" "$@" >/dev/null 2>&1; then echo 'ERROR: unexpected verification success' >&2; exit 1; fi; }
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$tmp/other-private.pem"
openssl pkey -in "$tmp/other-private.pem" -pubout -out "$tmp/other-public.pem"
reject "$out" "$tmp/other-public.pem"
mkdir "$tmp/tampered"
ln -s "$out/image.tar" "$tmp/tampered/image.tar"
cp "$out/sbom.json" "$out/provenance.json" "$out/provenance.sig" "$tmp/tampered/"
printf ' ' >> "$tmp/tampered/provenance.json"
reject "$tmp/tampered" "$out/lab-public.pem"
cp "$out/provenance.json" "$tmp/tampered/provenance.json"
printf ' ' >> "$tmp/tampered/sbom.json"
reject "$tmp/tampered" "$out/lab-public.pem"
cp "$out/sbom.json" "$tmp/tampered/sbom.json"
unlink "$tmp/tampered/image.tar"
printf 'not the reviewed image\n' > "$tmp/tampered/image.tar"
reject "$tmp/tampered" "$out/lab-public.pem"
echo 'PASS: wrong key, modified manifest, altered SBOM and substituted archive rejected'

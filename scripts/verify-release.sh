#!/usr/bin/env bash
# The trusted public key MUST come from a separately authenticated source.
set -euo pipefail
[[ $# == 2 ]] || { echo 'Usage: verify-release.sh EVIDENCE_DIRECTORY TRUSTED_PUBLIC_KEY' >&2; exit 2; }
root=$(cd "$(dirname "$0")" && pwd)
directory=$1
trusted_key=$2
openssl dgst -sha256 -verify "$trusted_key" -signature "$directory/provenance.sig" "$directory/provenance.json"
python3 "$root/provenance.py" verify "$directory"
echo 'PASS: trusted key signature and image/SBOM digests verified'

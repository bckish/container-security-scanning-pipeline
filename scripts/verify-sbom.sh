#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
[[ ! -e "$out/image.tar" && ! -e "$out/sbom.json" && ! -e "$out/provenance.json" ]]
image=portfolio/secure-api:local
docker build -t "$image" .
arch=$(docker image inspect "$image" --format '{{.Architecture}}')
id=$(docker image inspect "$image" --format '{{.Id}}')
docker image save --platform "linux/$arch" -o "$out/image.tar" "$image"
docker run --rm --network none -e SYFT_CHECK_FOR_APP_UPDATE=false -v "$out/image.tar:/image.tar:ro" anchore/syft:v1.57.2@sha256:e97e20b6e6d1699c60296b66ab337941724f9bd06ac279d893eda89601fc4b2a scan docker-archive:/image.tar -o syft-json > "$out/sbom.json"
python3 scripts/provenance.py "$out" "$id"
container=$(docker run -d --network none --read-only --cap-drop ALL --security-opt no-new-privileges "$image")
trap 'docker rm -f "$container" >/dev/null' EXIT
for attempt in {1..15}; do
  if docker exec "$container" python3 -c 'import os,urllib.request,json; assert os.getuid()==10001; assert json.load(urllib.request.urlopen("http://127.0.0.1:8080/healthz"))=={"status":"ok"}'; then
    echo "PASS: non-root isolated runtime and digest-bound SBOM; evidence: $out"
    exit 0
  fi
  sleep 1
done
exit 1

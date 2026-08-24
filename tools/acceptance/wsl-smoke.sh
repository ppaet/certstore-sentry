#!/usr/bin/env bash
set -euo pipefail

repo="${1:-/mnt/e/Codes/certstore-sentry}"
cd "$repo"
export GOROOT="$repo/.tmp/wsl-go"
export GOPATH="$repo/.tmp/wsl-gopath"
export GOCACHE="$repo/.tmp/wsl-gocache"
export PATH="$GOROOT/bin:$PATH"

go test ./...
CGO_ENABLED=1 CC="$repo/.tmp/wsl-zig/zig cc" go test -race ./...
go vet ./...
go build -o .tmp/final-linux ./cmd/certstore-sentry

./.tmp/final-linux scan --format json --output .tmp/final-linux-scan.json \
  2>.tmp/final-linux-scan.stderr
python3 -c 'import json; d=json.load(open(".tmp/final-linux-scan.json")); print("LINUX_SCAN id=%s platform=%s certificates=%d findings=%d risk=%s/%s pem=%d" % (d["id"],d["platform"],len(d["certificates"]),len(d["findings"]),d["risk_level"],d["risk_score"],sum(bool(c.get("pem")) for c in d["certificates"])))'

./.tmp/final-linux serve --config configs/local.yaml --listen 127.0.0.1:18797 \
  --database .tmp/final-linux-api-current.db >.tmp/final-linux-api.log 2>&1 &
server_pid=$!
cleanup() {
  kill "$server_pid" 2>/dev/null || true
  wait "$server_pid" 2>/dev/null || true
}
trap cleanup EXIT

ready=false
for attempt in {1..60}; do
  if curl -fsS http://127.0.0.1:18797/healthz >/dev/null 2>&1; then
    ready=true
    break
  fi
  sleep 0.5
done
if [[ "$ready" != true ]]; then
  echo "Linux API did not become ready" >&2
  exit 1
fi

curl -fsS -X POST -H "Content-Type: application/json" -d '{}' \
  http://127.0.0.1:18797/api/v1/scans >.tmp/final-linux-api-scan.json
curl -fsS http://127.0.0.1:18797/api/v1/version >.tmp/final-linux-api-version.json
curl -fsS http://127.0.0.1:18797/api/v1/dashboard >.tmp/final-linux-api-dashboard.json
curl -fsS 'http://127.0.0.1:18797/api/v1/certificates?page_size=5&view=installation' \
  >.tmp/final-linux-api-certs.json
python3 -c 'import json; s=json.load(open(".tmp/final-linux-api-scan.json")); v=json.load(open(".tmp/final-linux-api-version.json")); d=json.load(open(".tmp/final-linux-api-dashboard.json")); c=json.load(open(".tmp/final-linux-api-certs.json")); print("LINUX_API schema=%s scan=%s dashboard=%d installations=%d" % (v["api_schema_version"],s["id"],d["certificate_count"],c["pagination"]["total"]))'

cleanup
trap - EXIT
if ss -ltn | grep -q ':18797 '; then
  echo "Linux API still listening on port 18797" >&2
  exit 1
fi

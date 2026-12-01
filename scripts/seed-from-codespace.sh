#!/usr/bin/env bash
# Run once inside the old Codespace. Packs the openbot-data volume, encrypts it
# with the ArashCloud public key (only the OB_KEY secret can open it), and serves
# the encrypted file on port 8765 so the ArashCloud workflow can download it.
# No git repo is needed in the Codespace.
set -euo pipefail
PUB="age100scgmufsttg4jw037dzkdks5s3k7809tckuzysgp4why6m26dqq9qtkwj"
command -v age >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq age; }
docker stop -t 60 openbot || true
W="$HOME/arashcloud-seed"; rm -rf "$W"; mkdir -p "$W"
docker run --rm -v openbot-data:/data alpine tar czf - -C /data . | age -r "$PUB" > "$W/seed.age"
test -s "$W/seed.age"
sha256sum "$W/seed.age" | cut -d' ' -f1 > "$W/seed.sha256"
pkill -f "http.server 8765" 2>/dev/null || true
nohup python3 -m http.server 8765 --directory "$W" >/tmp/seed-http.log 2>&1 &
sleep 2
curl -fsS -o /dev/null "http://localhost:8765/seed.age"
# Try to make the port public (works when the Codespace token allows it; otherwise set it in the Ports panel).
gh codespace ports visibility 8765:public -c "${CODESPACE_NAME:-}" >/dev/null 2>&1 || true
URL="https://${CODESPACE_NAME}-8765.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}/seed.age"
echo "SEED_OK url=$URL size=$(stat -c%s "$W/seed.age") sha256=$(cat "$W/seed.sha256")"

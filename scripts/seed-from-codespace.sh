#!/usr/bin/env bash
# Run once inside the old Codespace: packs the openbot-data volume, encrypts it
# with the ArashCloud public key, and pushes it to the arashcloud-seed branch.
set -euo pipefail
PUB="age100scgmufsttg4jw037dzkdks5s3k7809tckuzysgp4why6m26dqq9qtkwj"
command -v age >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq age; }
docker stop -t 60 openbot || true
W=$(mktemp -d)
docker run --rm -v openbot-data:/data alpine tar czf - -C /data . | age -r "$PUB" > "$W/seed.age"
cd "$W" && split -b 90m seed.age seed.part. && rm seed.age
REPO_DIR=$(dirname "$(ls -d /workspaces/*/.git | head -1)")
cd "$REPO_DIR"
git worktree add --orphan -b arashcloud-seed "$W/wt" 2>/dev/null || { git worktree add --detach "$W/wt"; cd "$W/wt"; git checkout --orphan arashcloud-seed; git rm -rfq . || true; cd "$REPO_DIR"; }
mv "$W"/seed.part.* "$W/wt/"
cd "$W/wt" && git add seed.part.* && git -c user.name=arashcloud -c user.email=arashcloud@users.noreply.github.com commit -qm "ArashCloud encrypted seed" && git push -f origin arashcloud-seed
echo "SEED_OK repo=$(git remote get-url origin)"

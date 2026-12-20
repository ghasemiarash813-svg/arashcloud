#!/usr/bin/env bash
# Encrypt Paseo + OpenCode data and projects, force-push to branch paseo-state.
set -euo pipefail
cd "$HOME"
PATHS=".paseo"
for p in .config/opencode .local/share/opencode .local/state/opencode code; do [ -e "$p" ] && PATHS="$PATHS $p"; done
tar czf - --exclude='.paseo/models' --exclude='.paseo/run' --exclude='.paseo/runtime' --exclude='.paseo/terminal-worker' --exclude='*.log' --exclude='node_modules' $PATHS \
  | age -r "$(cat "$GITHUB_WORKSPACE/age.pub")" > /tmp/home.tar.gz.age
ls -la /tmp/home.tar.gz.age
W=$(mktemp -d); cd "$W"
git init -q && git checkout -q -b paseo-state
cp /tmp/home.tar.gz.age .
git -c user.name=paseocloud -c user.email=paseocloud@users.noreply.github.com add home.tar.gz.age
git -c user.name=paseocloud -c user.email=paseocloud@users.noreply.github.com commit -qm "state $(date -u +%FT%TZ)"
git push -q -f "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" paseo-state
echo "state pushed"

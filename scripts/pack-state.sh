#!/usr/bin/env bash
# Pack MausBot data, encrypt with age to state/home.tar.gz.age; optionally push to the "state" branch.
set -o pipefail
cd "$HOME"
P=".openmausbot"
for d in .claude .claude.json .codex .cursor .grok .copilot .config/opencode .local/share/opencode .omp .vibe .agent-browser; do
  [ -e "$d" ] && P="$P $d"
done
tar czf - --exclude='.openmausbot/cloudflared*' --exclude='.agent-browser/browsers' $P 2>/dev/null \
  | age -r "$(cat "$GITHUB_WORKSPACE/age.pub")" > /tmp/new.age || exit 1
mkdir -p "$GITHUB_WORKSPACE/state"
mv /tmp/new.age "$GITHUB_WORKSPACE/state/home.tar.gz.age"
SZ=$(stat -c %s "$GITHUB_WORKSPACE/state/home.tar.gz.age")
echo "Packed state: $SZ bytes"
if [ "$1" = "push" ] && [ "$SZ" -lt 94000000 ]; then
  T=$(mktemp -d); cp "$GITHUB_WORKSPACE/state/home.tar.gz.age" "$T/"
  cd "$T" && git init -q -b state && git add home.tar.gz.age \
   && git -c user.name=mauscloud -c user.email=mauscloud@users.noreply.github.com commit -qm "state $(date -u +%FT%TZ)" \
   && git push -qf "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" state:state \
   && echo "Pushed state branch"
  rm -rf "$T"
elif [ "$1" = "push" ]; then
  echo "State too big for branch; removing stale branch so cache stays newest"
  git -C "$GITHUB_WORKSPACE" push -q "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" :state 2>/dev/null || true
fi

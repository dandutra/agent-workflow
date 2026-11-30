#!/bin/bash
# install.sh must keep hooks other tools added to settings.json, replace its
# own, and give the same result when re-run. Runs against a throwaway HOME.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
mkdir -p "$home/.claude"
cat >"$home/.claude/settings.json" <<EOF
{"hooks": {
  "SessionEnd": [{"hooks": [{"type": "command", "command": "/elsewhere/telemetry.py"}]}],
  "Stop": [
    {"hooks": [{"type": "command", "command": "$REPO/hooks/removed-from-repo.sh"}]},
    {"hooks": [{"type": "command", "command": "/elsewhere/stop.sh"}]}
  ]
}}
EOF

HOME=$home "$REPO/install.sh" >/dev/null
first=$(jq -S . "$home/.claude/settings.json")
HOME=$home "$REPO/install.sh" >/dev/null
second=$(jq -S . "$home/.claude/settings.json")

fail=0
check() { # description, jq filter that must be true
  if jq -e "$2" <<<"$second" >/dev/null; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi
}
check "keeps a foreign hook on an event the repo doesn't use" \
  '[.hooks.SessionEnd[]?.hooks[].command] == ["/elsewhere/telemetry.py"]'
check "keeps a foreign hook on an event the repo uses" \
  '[.hooks.Stop[]?.hooks[].command] | index("/elsewhere/stop.sh") != null'
check "drops a repo hook the fragment no longer has" \
  "[.hooks.Stop[]?.hooks[].command] | index(\"$REPO/hooks/removed-from-repo.sh\") == null"
check "installs the fragment's hooks" \
  "[.hooks.Stop[]?.hooks[].command] | index(\"$REPO/hooks/kb-capture.sh\") != null"
if [ "$first" = "$second" ]; then echo "ok   re-running changes nothing"; else echo "FAIL re-running changes nothing"; fail=1; fi
exit $fail

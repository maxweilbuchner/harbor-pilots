#!/bin/sh
# Validates every pilot with Harbor's decoder (harbor-cli pilot check) and assembles build/pilots.json, the list
# as it is published: {"sequence": <now>, "pilots": [...]}. Exit 0 = every pilot keeps the format's rules.
#   HARBOR_CLI=<path>   harbor-cli to use; default: built from a Harbor checkout beside this one (../harbor)
set -eu
cd "$(dirname "$0")/.."
if [ -z "${HARBOR_CLI:-}" ]; then
  [ -d ../harbor ] || { echo "check: no ../harbor checkout; set HARBOR_CLI" >&2; exit 1; }
  if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app ]; then export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; fi
  (cd ../harbor && swift build --build-system native --product harbor-cli >/dev/null 2>&1) || { echo "check: harbor-cli does not build" >&2; exit 1; }
  HARBOR_CLI="$(cd ../harbor && swift build --build-system native --show-bin-path 2>/dev/null)/harbor-cli"
fi
status=0
for f in pilots/*.json; do
  "$HARBOR_CLI" pilot check "$f" || status=1
  # A pilot's file is named after its id, so two files can't carry the same pilot.
  id=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$f") || status=1
  [ "pilots/$id.json" = "$f" ] || { echo "check: $f carries the id \"$id\"; name it pilots/$id.json" >&2; status=1; }
done
[ $status -eq 0 ] || exit 1
mkdir -p build
python3 -I - pilots/*.json > build/pilots.json <<'PY'
import json, sys, time
print(json.dumps({"sequence": int(time.time()), "pilots": [json.load(open(f)) for f in sorted(sys.argv[1:])]}, indent=1))
PY
echo "check: build/pilots.json ($(ls pilots/*.json | wc -l | tr -d ' ') pilots)"

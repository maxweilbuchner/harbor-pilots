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
  # A pilot's file is named after its id, so two files can't carry the same pilot. The one exception is
  # pilots/<id>.older.json: the same pilot without the keys that Harbors already released don't know. They
  # refuse a pilot with such a key, and take the first entry under an id that they can read; the list is in
  # the order of the file names, so the copy follows the pilot.
  id=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$f") || status=1
  case "$f" in
    "pilots/$id.json") "$HARBOR_CLI" pilot check "$f" || status=1 ;;
    "pilots/$id.older.json")
      # harbor-cli holds a pilot's file to the name <id>.json, so the copy is checked under that name.
      d=$(mktemp -d); cp "$f" "$d/$id.json"; "$HARBOR_CLI" pilot check "$d/$id.json" || status=1; rm -r "$d"
      python3 -I - "pilots/$id.json" "$f" <<'PY' || { echo "check: $f is not pilots/$id.json with keys left out" >&2; status=1; }
import json, sys
def within(old, new):
    if isinstance(old, dict) and isinstance(new, dict): return all(k in new and within(v, new[k]) for k, v in old.items())
    return old == new
old, new = json.load(open(sys.argv[2])), json.load(open(sys.argv[1]))
# The copy's revision may stay behind: a Harbor that can't apply what a revision added must not record it.
sys.exit(0 if old.pop("revision") <= new["revision"] and within(old, new) else 1)
PY
      ;;
    *) echo "check: $f carries the id \"$id\"; name it pilots/$id.json" >&2; status=1 ;;
  esac
done
[ $status -eq 0 ] || exit 1
mkdir -p build
python3 -I - pilots/*.json > build/pilots.json <<'PY'
import json, sys, time
print(json.dumps({"sequence": int(time.time()), "pilots": [json.load(open(f)) for f in sorted(sys.argv[1:])]}, indent=1))
PY
echo "check: build/pilots.json ($(ls pilots/*.json | wc -l | tr -d ' ') entries)"

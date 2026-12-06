#!/bin/sh
# The owner's step: checks the pilots, signs the list with the pilot key (~/.config/harbor/pilot-signing.key,
# never in a repository or in CI) and uploads pilots.json and pilots.json.sig to the release "feed", which Harbor
# reads. The signature goes up first and the list last, and Harbor keeps its last verified list when the two
# don't match, so a reader in between loses nothing. Refuses unless everything is committed and pushed: what is
# published is what the repository shows.
set -eu
cd "$(dirname "$0")/.."
REPO=maxweilbuchner/harbor-pilots
export PATH="/opt/homebrew/bin:$PATH"
[ -z "$(git status --porcelain)" ] || { echo "publish: there are uncommitted changes; commit them first" >&2; exit 1; }
git fetch -q origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "publish: HEAD is not origin/main; push first" >&2; exit 1; }
scripts/check.sh
if [ -z "${HARBOR_CLI:-}" ]; then HARBOR_CLI="$(cd ../harbor && swift build --build-system native --show-bin-path 2>/dev/null)/harbor-cli"; fi
"$HARBOR_CLI" sign-pilots build/pilots.json
gh release view feed --repo "$REPO" >/dev/null 2>&1 || gh release create feed --repo "$REPO" --title "Pilot list" \
  --notes "The signed list of pilots that Harbor reads. Built from the main branch by scripts/publish.sh."
gh release upload feed --repo "$REPO" --clobber build/pilots.json.sig
gh release upload feed --repo "$REPO" --clobber build/pilots.json
echo "publish: $(git rev-parse --short HEAD) is live at https://github.com/$REPO/releases/download/feed/pilots.json"

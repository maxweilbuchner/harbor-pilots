# Harbor pilots

Pilots for [Harbor](https://github.com/maxweilbuchner/harbor), the Mac app that runs Windows programs. A pilot
is one JSON file that describes how one program is set up: the Windows components its environment needs, a few
settings, how its installer runs, and which of its programs appear in Harbor's library. A pilot is data. It
carries no scripts.

Harbor only uses pilots from the signed list published here: `pilots.json` and `pilots.json.sig`, the two files
of the release [`feed`](https://github.com/maxweilbuchner/harbor-pilots/releases/tag/feed). The list is signed
with a key that is in no repository and on no build server; Harbor refuses a list whose signature doesn't match
the key it was built with.

## Layout

- `pilots/<id>.json`: one pilot each, in format 1. The format and its rules are described in Harbor's
  [`docs/ARCHITECTURE.md`](https://github.com/maxweilbuchner/harbor/blob/main/docs/ARCHITECTURE.md) under
  "Pilots".
- `pilots/<id>.older.json`: the same pilot without the keys that Harbors already released don't know. Such a
  Harbor refuses a pilot with a key it doesn't know and takes the next entry under the same id, so a pilot
  that gains a new key keeps this copy until those Harbors are gone.
- `scripts/check.sh`: validates every pilot with Harbor's own decoder and assembles `build/pilots.json`.
- `scripts/publish.sh`: the owner's step. Signs the list and uploads both files to the release `feed`.

## Changing a pilot

Raise the pilot's `revision` with every change to what it sets up: Harbor brings environments set up by an older
revision to the new one. Then run the check:

```sh
scripts/check.sh            # needs a Harbor checkout beside this one (../harbor), or HARBOR_CLI=<path to harbor-cli>
```

A pilot that needs a certain Harbor says so in `requires` (`appBuild`, `runtime`); older Harbors pass it over.

## Publishing (owner only)

```sh
scripts/publish.sh          # check, sign with ~/.config/harbor/pilot-signing.key, upload to the release "feed"
```

Requests for a program without a pilot go to
[Harbor's issues](https://github.com/maxweilbuchner/harbor/issues).

## Licence

GPL-3.0, like Harbor. The programs a pilot sets up are their makers'; a pilot downloads them from their makers
and contains none of them.

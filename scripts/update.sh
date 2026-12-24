#!/bin/sh
# Replaces src and the tests of upstream with those of a commit of Pascal Script, which has no
# releases.
# Usage: scripts/update.sh 20c4c18
# Then look at the changes with git diff, run tests/run.sh, and compare
# packages/PascalScript.dpk with the units. When arti.patch no longer fits, look at each change
# again.
set -e
if [ $# -ne 1 ]; then
  echo "Usage: $0 <commit of Pascal Script>" >&2
  exit 2
fi
COMMIT=$1
cd "$(dirname "$0")/.."
PATCH=$(pwd)/scripts/arti.patch
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
trap 'exit 1' HUP INT TERM
git clone --quiet https://github.com/remobjects/pascalscript.git "$WORK/upstream"
git -C "$WORK/upstream" -c core.autocrlf=false checkout --quiet "$COMMIT"
FROM=$WORK/upstream/Source
mkdir -p "$WORK/new/src" "$WORK/new/tests/upstream"
cp "$FROM"/uPS*.pas "$FROM"/*.inc "$WORK/new/src/"
# COM is only there on Windows.
rm "$WORK/new/src/uPSC_comobj.pas" "$WORK/new/src/uPSR_comobj.pas" \
  "$WORK/new/src/uPSComponent_COM.pas"
cp "$WORK/upstream/dunit"/*.pas "$WORK/new/tests/upstream/"
(cd "$WORK/new" && GIT_CEILING_DIRECTORIES="$WORK" git apply --whitespace=nowarn "$PATCH")
rm -rf src tests/upstream
mv "$WORK/new/src" src
mv "$WORK/new/tests/upstream" tests/upstream
cp "$FROM/PascalScript_Core_Glyphs.res" design/
cp "$WORK/upstream/LICENSE.md" LICENSE.md
echo "src has Pascal Script $(git -C "$WORK/upstream" log -1 --format='%h of %cs')."

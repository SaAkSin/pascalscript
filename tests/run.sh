#!/bin/sh
# Compiles the units with the options of Arti Studio, and runs the tests.
# Set FPC to the compiler to choose another one.
# With ARTI_STUDIO as the folder of the sources of Arti Studio, the units for its VCL, the
# components and the palette are compiled and tested as well.
set -e
cd "$(dirname "$0")/.."
PACKAGE_PATHS='-Fusrc -Fisrc -Futests/upstream'
. scripts/fpc.sh
OUT=build/tests
rm -rf "$OUT"
mkdir -p "$OUT"
if [ -n "$ARTI_STUDIO" ]; then
  PACKAGE_PATHS="$PACKAGE_PATHS -dVCL_HEADLESS -Fudesign -Fu$ARTI_STUDIO/src/vcl
    -Fu$ARTI_STUDIO/src/vcl/lnet -Fi$ARTI_STUDIO/src/vcl/lnet -Fu$ARTI_STUDIO/src/ide
    -Fu$ARTI_STUDIO/src/packages -Fu$ARTI_STUDIO/src/terminal -Fu$ARTI_STUDIO/src/sql
    -Fu$ARTI_STUDIO/src/uml -Fu$ARTI_STUDIO/src/paravel/src"
  export VCL_HEADLESS=1
fi
# These units need the VCL.
NEEDS_VCL='uPS[CR]_(buttons|controls|extctrls|forms|graphics|menus|stdctrls)|uPSComponent_(Controls|Forms|StdCtrls)'
# A program that uses every unit, so that none is forgotten
{
  echo 'program AllUnits;'
  echo 'uses'
  find src -name '*.pas' | sort | sed 's|.*/||; s|\.pas$||' |
    if [ -n "$ARTI_STUDIO" ]; then cat; else grep -vE "^($NEEDS_VCL)\$"; fi |
    sed '$!s|$|,|; $s|$|;|'
  echo 'begin'
  echo 'end.'
} > "$OUT/AllUnits.dpr"
compile -v0e "-FU$OUT" "-FE$OUT" "$OUT/AllUnits.dpr"
"$OUT/AllUnits"
# The package for the palette has to name every unit.
sed -n "s|.* in '\.\./\(.*\)'.*|\1|p" packages/PascalScript.dpk | sort > "$OUT/listed"
find src design -name '*.pas' | sort > "$OUT/found"
diff "$OUT/listed" "$OUT/found"
compile -v0e -gl "-FU$OUT" "-FE$OUT" tests/PascalScriptTests.dpr
"$OUT/PascalScriptTests"
compile -v0e -gl "-FU$OUT" "-FE$OUT" tests/UpstreamTests.dpr
"$OUT/UpstreamTests" > "$OUT/upstream.txt" || { cat "$OUT/upstream.txt"; exit 1; }
grep '^Number' "$OUT/upstream.txt"
grep -q '^Number of errors: *0$' "$OUT/upstream.txt"
grep -q '^Number of failures: *0$' "$OUT/upstream.txt"
if [ -n "$ARTI_STUDIO" ]; then
  compile -v0e -gl "-FU$OUT" "-FE$OUT" tests/ComponentTests.dpr
  "$OUT/ComponentTests"
  compile -v0e -gl "-FU$OUT" "-FE$OUT" tests/DesignTests.dpr
  "$OUT/DesignTests" "$(pwd)/packages/PascalScript.dpk"
fi

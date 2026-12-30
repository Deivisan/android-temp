#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d "${TMPDIR:?}/install-ui.XXXXXX")
trap 'rm -rf "$d"' EXIT
export MODPATH="$d/module"
cp -a module/ArchLinux "$MODPATH"
ui_print(){ echo "$1"; }
abort(){ echo "$1"; exit 1; }
( . "$MODPATH/customize.sh" ) > "$d/log"
grep -F 'Lite' "$d/log"
grep -F 'WebUI' "$d/log"
tail -1 "$d/log" | grep -F 'Deivison Santana'
rm "$MODPATH/bin/arch-install"
if ( . "$MODPATH/customize.sh" ) >"$d/log" 2>&1; then echo 'FAIL: módulo incompleto'; exit 1; fi
grep -F 'arch-install' "$d/log"
echo PASS-customize

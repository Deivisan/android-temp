#!/usr/bin/env bash
# build-release.sh — gera APK + zips Lite/Full e atualiza update.json/update-full.json.
# Deriva versao/versionCode de android/app/build.gradle.kts e module/ArchLinux/module.prop.
set -euo pipefail
cd "$(dirname "$0")/.."
VER=$(sed -n 's/.*versionName = "\(.*\)".*/\1/p' android/app/build.gradle.kts | head -1)
VCODE=$(sed -n 's/.*versionCode = \([0-9]*\).*/\1/p' android/app/build.gradle.kts | head -1)
MODV=$(sed -n 's/^version=//p' module/ArchLinux/module.prop | head -1)
MODC=$(sed -n 's/^versionCode=//p' module/ArchLinux/module.prop | head -1)
TAG=${RELEASE_TAG:-v$MODV}
[ -n "$VER" ] && [ -n "$MODV" ] || { echo 'build-release: versao nao encontrada' >&2; exit 1; }

bash scripts/build-apk.sh
APK="out/ArchLinux-app-v$VER.apk"
APKSHA=$(sha256sum "$APK" | awk '{print $1}')

sed -i -e "s|^RELEASE_TAG=.*|RELEASE_TAG=$TAG|" \
  -e "s|^TERMINAL_VERSIONCODE=.*|TERMINAL_VERSIONCODE=$VCODE|" \
  -e "s|^TERMINAL_APK_URL=.*|TERMINAL_APK_URL=https://github.com/Deivisan/android-temp/releases/download/$TAG/ArchLinux-app-v$VER.apk|" \
  -e "s|^TERMINAL_APK_SHA256=.*|TERMINAL_APK_SHA256=$APKSHA|" \
  -e "s|https://github.com/Deivisan/android-temp/releases/download/v[^/]*/|https://github.com/Deivisan/android-temp/releases/download/$TAG/|g" module/ArchLinux/config.env

bash scripts/build-full.sh
. module/ArchLinux/config.env
LITE="out/ArchLinux-Lite-$TAG.zip"
FULL="out/ArchLinux-Full-$TAG.zip"
LSHA=$(sha256sum "$LITE" | awk '{print $1}')
FSHA=$(sha256sum "$FULL" | awk '{print $1}')
ROOTFS_FILE="out/$(basename "$(sed -n 's|^ROOTFS_URL=||p' module/ArchLinux/config.env)")"
sha256sum "$APK" "$LITE" "$FULL" "$ROOTFS_FILE" \
  "out/${TERMUX_APK_URL##*/}" "out/${TERMUX_API_APK_URL##*/}" "out/${TERMUX_STYLING_APK_URL##*/}" \
  > "out/ArchLinux-$TAG-SHA256SUMS"

python3 - "$TAG" "$MODV" "$MODC" "$LSHA" "$FSHA" <<'PYEOF'
import json, sys
from pathlib import Path
tag, ver, code, lsha, fsha = sys.argv[1:6]
base = 'https://github.com/Deivisan/android-temp/releases/download/' + tag + '/'
for name, asset, sha in (('update.json', f'ArchLinux-Lite-{tag}.zip', lsha), ('update-full.json', f'ArchLinux-Full-{tag}.zip', fsha)):
    Path(name).write_text(json.dumps({'version': ver, 'versionCode': int(code), 'zipUrl': base + asset, 'changelog': 'https://github.com/Deivisan/android-temp/releases/tag/' + tag, 'sha256': sha}, indent=2) + chr(10))
PYEOF
echo "OK: $TAG (app $VER code $VCODE; modulo $MODV code $MODC)"
ls -la "$APK" "$LITE" "$FULL" update.json update-full.json

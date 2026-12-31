#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source module/ArchLinux/config.env
VER=$(sed -n 's/.*versionName = "\(.*\)".*/\1/p' android/app/build.gradle.kts | head -1)
MODV=$(sed -n 's/^version=//p' module/ArchLinux/module.prop | head -1)
MODC=$(sed -n 's/^versionCode=//p' module/ArchLinux/module.prop | head -1)
TAG=${RELEASE_TAG:-v$MODV}
mkdir -p out
d=$(mktemp -d "$PWD/out/.full.XXXXXXXX")
trap 'rm -rf -- "$d"' EXIT
cp -a module/ArchLinux "$d/mod"
# Lite online
cp -a "$d/mod" "$d/lite"
sed -i -e "s/^version=.*/version=${MODV}-lite/" \
  -e "s|^versionCode=.*|versionCode=${MODC}|" "$d/lite/module.prop"
(cd "$d/lite" && zip -qr "$d/lite.zip" .)
test "$(stat -c %s "$d/lite.zip")" -le 31457280
unzip -tq "$d/lite.zip"
unzip -p "$d/lite.zip" bin/arch-install | cmp - module/ArchLinux/bin/arch-install
unzip -p "$d/lite.zip" module.prop | grep '^updateJson=https://'
# Full offline
mkdir "$d/mod/payload"
cp --reflink=auto "out/${ROOTFS_URL##*/}" "$d/mod/payload/rootfs.tar.gz"
cp --reflink=auto "out/${TERMUX_APK_URL##*/}" "$d/mod/payload/termux.apk"
cp --reflink=auto "out/ArchLinux-app-v${VER}.apk" "$d/mod/payload/archlinux.apk"
printf '\nOFFLINE=1\n' >> "$d/mod/config.env"
sed -i -e 's|^updateJson=.*|updateJson=https://raw.githubusercontent.com/Deivisan/android-temp/main/update-full.json|' \
  -e "s|^version=.*|version=${MODV}-full|" \
  -e "s|^versionCode=.*|versionCode=${MODC}|" \
  -e "s|^name=.*|name=Arch Linux (Full offline ${MODV})|" \
  -e 's|^description=.*|description=Arch Linux ARM offline em chroot no Android com root. Modulo KernelSU/derivados. Instala sem internet. Nao e ZIP de recovery.|' "$d/mod/module.prop"
(cd "$d/mod" && zip -0qr "$d/full.zip" .)
bash tests/check-full.sh "$d/full.zip" "$d/lite.zip" "$MODV"
mv "$d/lite.zip" "out/ArchLinux-Lite-${TAG}.zip"
sha256sum "out/ArchLinux-Lite-${TAG}.zip"
dest="out/ArchLinux-Full-${TAG}.zip"
mv "$d/full.zip" "$dest"
sha256sum "$dest"

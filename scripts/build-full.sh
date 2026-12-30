#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source module/ArchLinux/config.env
mkdir -p out
d=$(mktemp -d "$PWD/out/.full.XXXXXXXX")
trap 'rm -rf -- "$d"' EXIT
cp -a module/ArchLinux "$d/mod"
# O RC online acompanha o canal estável quando houver versão superior.
cp -a "$d/mod" "$d/lite"
sed -i -e 's/^version=.*/version=0.1-lite/' \
  -e 's|^versionCode=.*|versionCode=1|' "$d/lite/module.prop"
(cd "$d/lite" && zip -qr "$d/lite.zip" .)
test "$(stat -c %s "$d/lite.zip")" -le 31457280
unzip -tq "$d/lite.zip"
unzip -p "$d/lite.zip" bin/arch-install | cmp - module/ArchLinux/bin/arch-install
unzip -p "$d/lite.zip" module.prop | grep '^updateJson=https://'
mkdir "$d/mod/payload"
cp --reflink=auto "out/${ROOTFS_URL##*/}" "$d/mod/payload/rootfs.tar.gz"
cp --reflink=auto "out/${TERMUX_APK_URL##*/}" "$d/mod/payload/termux.apk"
cp --reflink=auto "out/ArchLinux-app-v0.1.apk" "$d/mod/payload/archlinux.apk"
printf '\nOFFLINE=1\n' >> "$d/mod/config.env"
sed -i -e 's|^updateJson=.*|updateJson=https://raw.githubusercontent.com/Deivisan/android-temp/main/update-full.json|' -e 's|^version=.*|version=0.1-full|' \
  -e 's|^versionCode=.*|versionCode=1|' \
  -e 's|^name=.*|name=Arch Linux (Full offline 0.1)|' \
  -e 's|^description=.*|description=Rodin Linux - Arch Linux ARM offline em chroot no Android. Modulo KernelSU/derivados (flasheavel). WebUI, sem depender do Termux. Reinicie e abra a WebUI. Nao e ZIP de recovery.|' "$d/mod/module.prop"
(cd "$d/mod" && zip -0qr "$d/full.zip" .)
bash tests/check-full.sh "$d/full.zip" "$d/lite.zip"
mv "$d/lite.zip" out/ArchLinux-Lite-v0.1.zip
sha256sum out/ArchLinux-Lite-v0.1.zip
dest=out/ArchLinux-Full-v0.1.zip
mv "$d/full.zip" "$dest"
sha256sum "$dest"

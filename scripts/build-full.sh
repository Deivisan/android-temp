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
sed -i -e 's/^version=.*/version=1.5.0-lite.rc10/' \
  -e 's/^versionCode=.*/versionCode=10500/' "$d/lite/module.prop"
(cd "$d/lite" && zip -qr "$d/lite.zip" .)
test "$(stat -c %s "$d/lite.zip")" -le 31457280
unzip -tq "$d/lite.zip"
unzip -p "$d/lite.zip" bin/arch-install | cmp - module/ArchLinux/bin/arch-install
unzip -p "$d/lite.zip" module.prop | grep '^updateJson=https://'
mkdir "$d/mod/payload"
cp --reflink=auto "out/${ROOTFS_URL##*/}" "$d/mod/payload/rootfs.tar.gz"
cp --reflink=auto "out/${TERMUX_APK_URL##*/}" "$d/mod/payload/termux.apk"
cp --reflink=auto "out/ArchLinux-app-v1.0.2.apk" "$d/mod/payload/archlinux.apk"
printf '\nOFFLINE=1\n' >> "$d/mod/config.env"
sed -i -e '/^updateJson=/d' -e 's/^version=.*/version=1.5.0-full.rc10/' \
  -e 's/^versionCode=.*/versionCode=10500/' \
  -e 's/^name=.*/name=Arch Linux (Full offline RC10)/' \
  -e 's/^description=.*/description=Rodin Linux - Arch Linux ARM offline em chroot no Android com KernelSU. Console WebUI, sem depender do Termux. Reinicie e abra a WebUI. Atualizacao manual. Nao e ZIP de recovery./' "$d/mod/module.prop"
(cd "$d/mod" && zip -0qr "$d/full.zip" .)
bash tests/check-full.sh "$d/full.zip" "$d/lite.zip"
mv "$d/lite.zip" out/ArchLinux-Lite-v1.5.0-rc10.zip
sha256sum out/ArchLinux-Lite-v1.5.0-rc10.zip
dest=out/ArchLinux-Full-v1.5.0-rc10.zip
mv "$d/full.zip" "$dest"
sha256sum "$dest"

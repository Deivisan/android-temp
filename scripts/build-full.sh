#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source module/ArchLinux/config.env
mkdir -p out
d=$(mktemp -d "$PWD/out/.full.XXXXXXXX")
trap 'rm -rf -- "$d"' EXIT
cp -a module/ArchLinux "$d/mod"
mkdir "$d/mod/payload"
cp --reflink=auto "out/${ROOTFS_URL##*/}" "$d/mod/payload/rootfs.tar.gz"
cp --reflink=auto "out/${TERMUX_APK_URL##*/}" "$d/mod/payload/termux.apk"
printf '\nOFFLINE=1\n' >> "$d/mod/config.env"
sed -i -e '/^updateJson=/d' -e 's/^version=.*/version=1.5.0-full.rc1/' \
  -e 's/^versionCode=.*/versionCode=10491/' \
  -e 's/^name=.*/name=Arch Linux (Full offline RC1)/' \
  -e 's/^description=.*/description=POCO X7 Pro (rodin) - Arch e Termux offline. Reinicie e abra a WebUI. Atualizacao manual. Nao e ZIP de recovery./' "$d/mod/module.prop"
(cd "$d/mod" && zip -0qr "$d/full.zip" .)
bash tests/check-full.sh "$d/full.zip"
dest=out/ArchLinux-Full-v1.5.0-rc1.zip
mv "$d/full.zip" "$dest"
sha256sum "$dest"

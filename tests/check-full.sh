#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
zip_list() { # lista arquivos do zip com Info-ZIP unzip -Z1 ou fallback unzip -l (busybox)
  if unzip -Z1 "$1" >/dev/null 2>&1; then unzip -Z1 "$1"; else unzip -l "$1" | awk '$1 ~ /^[0-9]+$/ && NF>=4 {print $4}'; fi
}
zip=${1:?ZIP Full}
VER=${3:-$(sed -n 's/^version=//p' module/ArchLinux/module.prop | head -1)}
source module/ArchLinux/config.env
unzip -tq "$zip"
prop=$(unzip -p "$zip" module.prop)
grep -qx 'id=ArchLinux' <<<"$prop"
grep -qx "version=${VER}-full" <<<"$prop"
grep -qx 'updateJson=https://raw.githubusercontent.com/Deivisan/android-temp/main/update-full.json' <<<"$prop"
unzip -p "$zip" config.env | grep -x 'OFFLINE=1'
lite=${2:?ZIP Lite}
for archive in "$zip" "$lite"; do
  expected() {
    (cd module/ArchLinux && find . -type f -printf '%P\n')
    if [ "$archive" = "$zip" ]; then printf '%s\n' payload/rootfs.tar.gz payload/termux.apk payload/archlinux.apk; fi
  }
  diff -u <(expected | sort) <(zip_list "$archive" | grep -v '/$' | sort)
  if zip_list "$archive" | grep -i '^META-INF/'; then exit 1; fi
  while read -r name; do
    case "$name" in module.prop|config.env|payload/*) continue ;; esac
    unzip -p "$archive" "$name" | cmp - "module/ArchLinux/$name"
  done < <(expected)
done
unzip -p "$lite" config.env | cmp - module/ArchLinux/config.env
unzip -p "$zip" config.env | cmp - <(cat module/ArchLinux/config.env; printf '\nOFFLINE=1\n')
for pair in "rootfs.tar.gz:$ROOTFS_SHA256" "termux.apk:$TERMUX_APK_SHA256" "archlinux.apk:$TERMINAL_APK_SHA256"; do
  unzip -p "$zip" "payload/${pair%:*}" | sha256sum | grep -F "${pair#*:}"
done
test "$(stat -c %s "$zip")" -lt 2147483648
unzip -p "$lite" module.prop | grep -Fx "version=${VER}-lite"
unzip -p "$lite" module.prop | grep -Fx 'updateJson=https://raw.githubusercontent.com/Deivisan/android-temp/main/update.json'
if zip_list "$lite" | grep '^payload/'; then exit 1; fi

echo PASS-FULL-LITE

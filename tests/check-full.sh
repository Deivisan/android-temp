#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
zip=${1:?ZIP Full}
source module/ArchLinux/config.env
unzip -tq "$zip"
prop=$(unzip -p "$zip" module.prop)
grep -qx 'id=ArchLinux' <<<"$prop"
grep -qx 'version=1.5.0-full.rc1' <<<"$prop"
if grep -q '^updateJson=' <<<"$prop"; then exit 1; fi
unzip -p "$zip" config.env | grep -x 'OFFLINE=1'
for name in customize.sh bin/arch-install bin/adapt webroot/index.html; do
  unzip -p "$zip" "$name" | cmp - "module/ArchLinux/$name"
done
for pair in "rootfs.tar.gz:$ROOTFS_SHA256" "termux.apk:$TERMUX_APK_SHA256"; do
  unzip -p "$zip" "payload/${pair%:*}" | sha256sum | grep -F "${pair#*:}"
done
test "$(stat -c %s "$zip")" -lt 2147483648
echo PASS-FULL

#!/bin/bash
# Valida config.env (URLs/sha do release) e a identidade do módulo 1.4.0.
set -euo pipefail
cd "$(dirname "$0")/.."

if grep -Eq '^[[:space:]]*permissive[[:space:]]' module/ArchLinux/sepolicy.rule; then echo "FAIL: dominio permissivo"; exit 1; fi
if grep -Eq '^[^#]*sepolicy apply' module/ArchLinux/bin/archctl; then echo "FAIL: aplica politica em runtime"; exit 1; fi
. module/ArchLinux/config.env

[ "${RELEASE_TAG:-}" = "v1.4.0" ]
case "$ROOTFS_URL" in *rootfs-archlinuxarm-rodin-20261229.tar.gz) ;; *) echo "ROOTFS_URL: $ROOTFS_URL"; exit 1 ;; esac
[ -z "$OFFICIAL_ROOTFS_URL" ] && [ -z "$OFFICIAL_ROOTFS_SHA256" ] || exit 1
case "$TERMUX_APK_URL" in *termux-0.119.0-beta.3-arm64.apk) ;; *) echo "TERMUX_APK_URL: $TERMUX_APK_URL"; exit 1 ;; esac
case "$TERMUX_API_APK_URL" in *termux-api-0.54.1.apk) ;; *) echo "TERMUX_API_APK_URL"; exit 1 ;; esac
case "$TERMUX_STYLING_APK_URL" in *termux-styling-0.32.1.apk) ;; *) echo "TERMUX_STYLING_APK_URL"; exit 1 ;; esac
case "$OPENCODE_URL" in *opencode-rodin-v2.5.1-rodin.4-linux-arm64.tar.gz) ;; *) echo "OPENCODE_URL: $OPENCODE_URL"; exit 1 ;; esac
[ "$OPENCODE_SHA256" = "92a903da7fcaeaafabe680716d35b776640926320b898a0dbd7086a56786afef" ]
grep -q '^version=1.4.0$' module/ArchLinux/module.prop
grep -q '^versionCode=10400$' module/ArchLinux/module.prop
echo "PASS: config.env e module.prop 1.4.0"

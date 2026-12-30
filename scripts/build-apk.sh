#!/usr/bin/env bash
# Gera o APK ArchLinux assinado e grava em out/ArchLinux-app-v<versionName>.apk.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
export JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk}
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Android/Sdk}
export PATH="$JAVA_HOME/bin:$PATH"
if [ -f "$HOME/.config/rodin/signing.env" ]; then source "$HOME/.config/rodin/signing.env"; fi
[ -n "${RODIN_KEYSTORE:-}" ] || { echo 'build-apk: RODIN_KEYSTORE ausente (veja ~/.config/rodin/signing.env)' >&2; exit 1; }
VER=$(sed -n 's/.*versionName = "\(.*\)".*/\1/p' "$ROOT/android/app/build.gradle.kts" | head -1)
[ -n "$VER" ] || { echo 'build-apk: versionName nao encontrado' >&2; exit 1; }
OUT="$ROOT/out/ArchLinux-app-v$VER.apk"
gradle -p "$ROOT/android" :app:assembleRelease
mkdir -p "$ROOT/out"
cp "$ROOT/android/app/build/outputs/apk/release/app-release.apk" "$OUT"
"$ANDROID_HOME/build-tools/37.0.0/apksigner" verify --print-certs "$OUT" | grep -E 'certificate SHA-256|Verifies' | head -4
sha256sum "$OUT"

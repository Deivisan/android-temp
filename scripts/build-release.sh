#!/usr/bin/env bash
# build-release.sh — monta os zips/APKs do release v1.4.0 em out/ (rodar no PC, raiz do repo)
# Requer: out/rootfs-archlinuxarm-rodin-*.tar.gz (+ .sha256) ja gerado no aparelho (Task 9)
# APKs fonte: APPSRC (default ~/.cache/tmp/opencode/rodin-install)
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=out
VERSION=${RELEASE_VERSION:-v1.4.0}
APPSRC=${APPSRC:-$HOME/.cache/tmp/opencode/rodin-install}
mkdir -p "$OUT"

# 1) modulo zip (<= 30 MB)
rm -f "$OUT/ArchLinux-module-$VERSION.zip"
# formato de modulo KernelSU/Magisk: module.prop na RAIZ do zip (ksud le "module.prop" direto do arquivo)
( cd module/ArchLinux && zip -qr "../../$OUT/ArchLinux-module-$VERSION.zip" . )
if ! unzip -Z1 "$OUT/ArchLinux-module-$VERSION.zip" | grep -qx "module.prop"; then
  echo "build-release: zip do modulo sem module.prop na raiz" >&2; exit 1
fi
if ! unzip -Z1 "$OUT/ArchLinux-module-$VERSION.zip" | grep -qx "customize.sh"; then
  echo "build-release: zip do modulo sem customize.sh (chmod +x dos scripts no ksud)" >&2; exit 1
fi
if unzip -Z1 "$OUT/ArchLinux-module-$VERSION.zip" | grep -q "^ArchLinux/"; then
  echo "build-release: zip do modulo nao pode ter pasta ArchLinux/ na raiz" >&2; exit 1
fi
sz=$(stat -c %s "$OUT/ArchLinux-module-$VERSION.zip")
if [ "$sz" -gt 31457280 ]; then
  echo "build-release: modulo zip ${sz}B > 30 MB (limite)" >&2; exit 1
fi
echo "modulo zip: $sz bytes (<= 30 MB ok)"

# 2) APKs -> out/ com os nomes dos assets
[ -f "$APPSRC/termux-0119b3.apk" ] || { echo "falta $APPSRC/termux-0119b3.apk" >&2; exit 1; }
[ -f "$APPSRC/termux-api.apk" ] || { echo "falta $APPSRC/termux-api.apk" >&2; exit 1; }
[ -f "$APPSRC/termux-styling.apk" ] || { echo "falta $APPSRC/termux-styling.apk" >&2; exit 1; }
cp "$APPSRC/termux-0119b3.apk" "$OUT/termux-0.119.0-beta.3-arm64.apk"
cp "$APPSRC/termux-api.apk" "$OUT/termux-api-0.54.1.apk"
cp "$APPSRC/termux-styling.apk" "$OUT/termux-styling-0.32.1.apk"

# 3) pc-installer zip: scripts na raiz + module/ArchLinux + apps + LEIA-ME.txt
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/pc-installer.XXXXXX")
trap 'rm -rf -- "$STAGE"' EXIT INT TERM
cp pc/install.sh pc/uninstall.sh pc/verify.sh pc/preflight.sh pc/install.ps1 pc/uninstall.ps1 pc/install.bat pc/uninstall.bat AGENTS.md "$STAGE/"
mkdir -p "$STAGE/module" "$STAGE/apps"
cp -a module/ArchLinux "$STAGE/module/"
cp "$OUT/termux-0.119.0-beta.3-arm64.apk" "$OUT/termux-api-0.54.1.apk" "$OUT/termux-styling-0.32.1.apk" "$STAGE/apps/"
cat > "$STAGE/LEIA-ME.txt" <<'EOF'
Arch Linux ARM (chroot) no POCO X7 Pro (rodin) - instalador de PC
=============================================================
Linux : ./install.sh            (ou ./install.sh --official / --local ARQ.tar)
Windows: install.bat            (ou install.bat -Official / -Local ARQ.tar)
Desinstalar: ./uninstall.sh [--purge --yes]  |  uninstall.bat [-Purge -Yes]
Verificar:   ./verify.sh       (criterios de aceite; exit 0 = tudo verde)
Modulo KSU:  ./install.sh --module-zip ArchLinux-module-v1.4.0.zip (sideload via ksud)
Agente de IA: leia AGENTS.md (playbook completo, erros e correcoes)
Requisitos: adb (Android platform-tools) no PATH, aparelho com KernelSU Next e
depuracao USB autorizada. O instalador cria ~/.ssh/rodin_arch e imprime o
comando ssh no final (porta 2222).
EOF
rm -f "$OUT/pc-installer-$VERSION.zip"
( cd "$STAGE" && zip -qr "$OLDPWD/$OUT/pc-installer-$VERSION.zip" . )

# 4) rootfs (precisa existir em out/)
ROOTFS=$(ls "$OUT"/rootfs-archlinuxarm-rodin-*.tar.gz 2>/dev/null | head -1 || true)
[ -n "$ROOTFS" ] || { echo "build-release: falta out/rootfs-archlinuxarm-rodin-*.tar.gz (rode build-rootfs.sh no aparelho e adb pull)" >&2; exit 1; }
[ -f "$ROOTFS.sha256" ] || { echo "build-release: falta $ROOTFS.sha256" >&2; exit 1; }

# 5) update.json (KernelSU Next/BakaSU: module.prop updateJson -> auto-update no gerenciador)
MODV=$(sed -n 's/^version=//p' module/ArchLinux/module.prop | head -1)
MODC=$(sed -n 's/^versionCode=//p' module/ArchLinux/module.prop | head -1)
MODSHA=$(sha256sum "$OUT/ArchLinux-module-$VERSION.zip" | awk '{print $1}')
cat > update.json <<EOF
{
  "version": "$MODV",
  "versionCode": $MODC,
  "zipUrl": "https://github.com/Deivisan/android-temp/releases/download/$VERSION/ArchLinux-module-$VERSION.zip",
  "changelog": "https://github.com/Deivisan/android-temp/releases/tag/$VERSION",
  "sha256": "$MODSHA"
}
EOF
echo "update.json: $MODV (code $MODC) sha256 $MODSHA"

echo "OK:"
ls -la "$OUT"
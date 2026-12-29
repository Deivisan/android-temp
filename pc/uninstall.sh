#!/usr/bin/env bash
# uninstall.sh — remove o modulo ArchLinux (e opcionalmente o chroot) no rodin via PC
# uso: uninstall.sh [--serial SERIAL] [--purge] [--yes]
#   --purge  tambem apaga /data/arch (dados do chroot); pede confirmacao ou --yes
set -euo pipefail

SERIAL=""; PURGE=0; YES=0
dief() { echo "uninstall: $*" >&2; exit 1; }
usage() {
  cat <<EOF
uso: uninstall.sh [--serial SERIAL] [--purge] [--yes]
  --serial S   aparelho alvo
  --purge      apaga tambem /data/arch (dados do chroot)
  --yes        nao pergunta (junto com --purge)
EOF
}
while [ $# -gt 0 ]; do
  case "$1" in
    --serial) SERIAL=${2:-}; shift 2 ;;
    --purge) PURGE=1; shift ;;
    --yes) YES=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) dief "opcao desconhecida: $1" ;;
  esac
done

if [ "$PURGE" = 1 ] && [ "$YES" != 1 ]; then
  if [ ! -t 0 ]; then
    dief "--purge apaga /data/arch (dados do chroot); confirme com --yes"
  fi
  read -r -p "apagar /data/arch (dados do chroot)? [s/N] " ans
  case "$ans" in
    s|S|sim|SIM|y|Y) YES=1 ;;
    *) echo "uninstall: cancelado"; exit 1 ;;
  esac
fi

command -v adb >/dev/null 2>&1 || dief "adb nao encontrado no PATH"
if [ -n "$SERIAL" ]; then
  STATE=$(adb devices | awk -v s="$SERIAL" 'NR>1 && $1==s {print $2; exit}')
  [ "$STATE" = device ] || dief "aparelho $SERIAL nao esta pronto (estado: ${STATE:-ausente})"
else
  LIST=$(adb devices | awk 'NR>1 && NF>=2 {print $1, $2}')
  N=$(printf '%s\n' "$LIST" | grep -c . || true)
  [ "$N" -eq 1 ] || dief "conecte exatamente um aparelho (ou use --serial)"
  SERIAL=$(printf '%s\n' "$LIST" | awk '{print $1}')
  STATE=$(printf '%s\n' "$LIST" | awk '{print $2}')
  [ "$STATE" = device ] || dief "aparelho $SERIAL em estado '$STATE'"
fi
ADB=(adb -s "$SERIAL")

"${ADB[@]}" shell "su -c 'rm -f /data/adb/arch-enter /data/data/com.termux/files/home/.termux/shell'" >/dev/null
"${ADB[@]}" shell "su -c 'rm -rf /data/adb/modules/ArchLinux'" >/dev/null
if [ "$PURGE" = 1 ] && [ "$YES" = 1 ]; then
  "${ADB[@]}" shell "su -c 'rm -rf /data/arch'" >/dev/null
  echo "uninstall: modulo + wrapper + /data/arch removidos"
else
  echo "uninstall: modulo e wrapper removidos; /data/arch preservado"
fi
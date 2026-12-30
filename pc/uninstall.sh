#!/usr/bin/env bash
# uninstall.sh — remove o modulo ArchLinux no rodin via PC
# uso: uninstall.sh [--serial SERIAL] [--purge] [--yes]

set -euo pipefail

SERIAL=""; PURGE=0; YES=0
dief() { echo "uninstall: $*" >&2; exit 1; }
usage() {
  cat <<EOF
uso: uninstall.sh [--serial SERIAL] [--purge] [--yes]
  --serial S   aparelho alvo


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

[ "$PURGE" = 0 ] || dief "purge bloqueado para proteger /data/arch"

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

"${ADB[@]}" shell "su -c 'sh /data/adb/modules/ArchLinux/bin/arch-install uninstall'" || dief "motor ausente ou desinstalacao falhou; dados preservados"

#!/usr/bin/env bash
# install.sh — instalador do Arch Linux ARM (chroot) no rodin via PC (adb + su)
#
# uso: install.sh [--serial SERIAL] [--official] [--local TARBALL] [--no-termux] [--no-module]
#   --official   baixa o tarball oficial da ArchLinuxARM e aplica o adapt no aparelho
#   --local TAR   usa um tarball local (rootfs nosso ou oficial) em vez de baixar
#   (sem flags)   usa o rootfs adaptado do release (online, no aparelho)
set -euo pipefail

DIR=$(cd "$(dirname "$0")" && pwd)
ROOT=$DIR
[ -d "$DIR/module/ArchLinux" ] || ROOT=$(cd "$DIR/.." && pwd)
MODULE=$ROOT/module/ArchLinux
APPS=$ROOT/apps

SERIAL=""; OFFICIAL=0; LOCAL=""; NO_TERMUX=0; NO_MODULE=0; KEY="$HOME/.ssh/rodin_arch"

dief() { echo "install: $*" >&2; exit 1; }
usage() {
  cat <<EOF
uso: install.sh [--serial SERIAL] [--official] [--local TARBALL] [--no-termux] [--no-module]
  --serial S    aparelho alvo (quando ha mais de um no adb)
  --official    usa o tarball oficial da ArchLinuxARM (fallback) + adapt
  --local TAR   usa um tarball local (enviado por adb)
  --no-termux   nao mexe nos APKs do Termux
  --no-module   nao reinstala o modulo (usa o que ja esta em /data/adb/modules)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --serial) SERIAL=${2:-}; shift 2 ;;
    --official) OFFICIAL=1; shift ;;
    --local) LOCAL=${2:-}; shift 2 ;;
    --no-termux) NO_TERMUX=1; shift ;;
    --no-module) NO_MODULE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) dief "opcao desconhecida: $1 (use --help)" ;;
  esac
done

command -v adb >/dev/null 2>&1 || dief "adb nao encontrado no PATH (instale Android platform-tools: https://developer.android.com/tools/releases/platform-tools)"

if [ -n "$SERIAL" ]; then
  STATE=$(adb devices | awk -v s="$SERIAL" 'NR>1 && $1==s {print $2; exit}')
  [ "$STATE" = device ] || dief "aparelho $SERIAL nao esta pronto (estado: ${STATE:-ausente}). Aceite 'Permitir depuracao USB' ou reconecte o cabo."
else
  LIST=$(adb devices | awk 'NR>1 && NF>=2 {print $1, $2}')
  N=$(printf '%s\n' "$LIST" | grep -c . || true)
  [ "$N" -gt 0 ] || dief "nenhum aparelho no adb (conecte o cabo e ative a depuracao USB)"
  [ "$N" -eq 1 ] || dief "mais de um aparelho conectado; use --serial SERIAL"
  SERIAL=$(printf '%s\n' "$LIST" | awk '{print $1}')
  STATE=$(printf '%s\n' "$LIST" | awk '{print $2}')
  [ "$STATE" = device ] || dief "aparelho $SERIAL em estado '$STATE' (unauthorized: aceite o popup 'Permitir depuracao USB'; offline: reconecte o cabo)"
fi
ADB=(adb -s "$SERIAL")

ROOTID=$("${ADB[@]}" shell 'su -c id' 2>&1 || true)
printf '%s' "$ROOTID" | grep -q 'uid=0' || dief "sem root via su no aparelho (KernelSU Next ativo? autorize o popup do su)"
echo "install: aparelho $SERIAL com root ok"

install_apk() {
  local pkg=$1 file=$2 out
  [ -f "$file" ] || { echo "install: APK ausente: $file (pulando $pkg)" >&2; return 0; }
  if out=$("${ADB[@]}" install -r "$file" 2>&1); then
    echo "install: $pkg instalado/atualizado"
  elif printf '%s' "$out" | grep -q 'INSTALL_FAILED_UPDATE_INCOMPATIBLE'; then
    echo "install: $pkg ja instalado de outro canal (assinatura diferente) — mantido, sem desinstalar" >&2
  else
    echo "install: aviso: falha ao instalar $pkg: $out" >&2
  fi
}

if [ "$NO_TERMUX" = 0 ]; then
  install_apk com.termux "$APPS/termux-0.119.0-beta.3-arm64.apk"
  install_apk com.termux.api "$APPS/termux-api-0.54.1.apk"
  install_apk com.termux.styling "$APPS/termux-styling-0.32.1.apk"
fi

PUSHED_MODULE=0
if [ "$NO_MODULE" = 0 ]; then
  [ -d "$MODULE" ] || dief "modulo nao encontrado em $MODULE"
  "${ADB[@]}" push "$MODULE" /data/local/tmp/ >/dev/null
  PUSHED_MODULE=1
fi

LOCAL_DEVICE=""
if [ -n "$LOCAL" ]; then
  [ -f "$LOCAL" ] || dief "tarball local nao existe: $LOCAL"
  "${ADB[@]}" push "$LOCAL" /data/local/tmp/rootfs-local.tar >/dev/null
  LOCAL_DEVICE=/data/local/tmp/rootfs-local.tar
fi

mkdir -p "$HOME/.ssh"
if [ ! -f "$KEY" ]; then
  ssh-keygen -q -t ed25519 -N "" -f "$KEY" -C "rodin-arch"
  echo "install: chave SSH criada em $KEY"
fi
"${ADB[@]}" push "$KEY.pub" /data/local/tmp/rodin_arch.pub >/dev/null

if [ "$PUSHED_MODULE" = 1 ]; then
  AINST=/data/local/tmp/ArchLinux/bin/arch-install
  ARGS="install --module-from /data/local/tmp/ArchLinux"
else
  AINST=/data/adb/modules/ArchLinux/bin/arch-install
  ARGS="install"
fi
ARGS="$ARGS --pubkey /data/local/tmp/rodin_arch.pub"
if [ "$OFFICIAL" = 1 ]; then
  ARGS="$ARGS --source official"
elif [ -n "$LOCAL_DEVICE" ]; then
  ARGS="$ARGS --source local $LOCAL_DEVICE"
fi

echo "install: rodando o motor no aparelho ($ARGS)"
"${ADB[@]}" shell "su -c 'sh $AINST $ARGS'" || dief "arch-install falhou (veja a saida acima)"

"${ADB[@]}" shell "su -c 'sh $AINST termux'" || echo "install: aviso: wrapper do Termux nao aplicado (Termux instalado?)" >&2

IP=$("${ADB[@]}" shell 'ip -4 route get 1.1.1.1' 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' | tr -d '\r')
echo
echo "Pronto."
if [ -n "$IP" ]; then
  echo "SSH: ssh -p 2222 -i $KEY deivi@$IP"
else
  echo "SSH: ssh -p 2222 -i $KEY deivi@<ip-do-aparelho>"
fi
#!/usr/bin/env bash
# install.sh — instalador do Arch Linux ARM (chroot) no rodin via PC (adb + su)
#
# uso: install.sh [--serial SERIAL] [--official] [--local TARBALL] [--module-zip ZIP]
#                 [--with-termux|--no-termux] [--no-module]
#   --official   baixa o tarball oficial da ArchLinuxARM e aplica o adapt no aparelho
#   --local TAR   usa um tarball local (rootfs nosso ou oficial) em vez de baixar
#   --module-zip  instala o modulo KernelSU via "ksud module install ZIP" (sideload)
#   (sem flags)   usa o rootfs adaptado do release (online, no aparelho)
set -euo pipefail

DIR=$(cd "$(dirname "$0")" && pwd)
ROOT=$DIR
[ -d "$DIR/module/ArchLinux" ] || ROOT=$(cd "$DIR/.." && pwd)
MODULE=$ROOT/module/ArchLinux
APPS=$ROOT/apps
CONFIG=$MODULE/config.env

SERIAL=""; OFFICIAL=0; LOCAL=""; NO_TERMUX=1; NO_MODULE=0; KEY="$HOME/.ssh/rodin_arch"; MODULE_ZIP=""

dief() { echo "install: $*" >&2; exit 1; }
usage() {
  cat <<EOF
uso: install.sh [--serial SERIAL] [--official] [--local TARBALL] [--module-zip ZIP] [--with-termux|--no-termux] [--no-module]
  --serial S     aparelho alvo (quando ha mais de um no adb)
  --official     usa o tarball oficial da ArchLinuxARM (fallback) + adapt
  --local TAR    usa um tarball local (enviado por adb)
  --module-zip Z instala o modulo KernelSU via ksud module install (zip do release)
  --with-termux  opcional: instala APKs do Termux e configura a ponte (requer root para o app)
  --no-termux    nao mexe nos APKs do Termux
  --no-module    nao reinstala o modulo (usa o que ja esta em /data/adb/modules)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --serial) SERIAL=${2:-}; shift 2 ;;
    --official) OFFICIAL=1; shift ;;
    --local) LOCAL=${2:-}; shift 2 ;;
    --module-zip) MODULE_ZIP=${2:-}; shift 2 ;;
    --with-termux) NO_TERMUX=0; shift ;;
    --no-termux) NO_TERMUX=1; shift ;;
    --no-module) NO_MODULE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) dief "opcao desconhecida: $1 (use --help)" ;;
  esac
done

cfg_get() { [ -f "$CONFIG" ] && sed -n "s/^$1=//p" "$CONFIG" | head -1 || true; }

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
printf '%s' "$ROOTID" | grep -q 'uid=0' || dief "sem root via su no aparelho (KernelSU Next/BakaSU ativo? autorize o popup do su no gerenciador)"
echo "install: aparelho $SERIAL com root ok"
if [ "$("${ADB[@]}" shell 'su -c "test -d /data/arch/usr && echo sim || echo nao"' | tr -d '\r' | tail -1)" = sim ]; then
  dief "Arch ja instalado; use Reparar na WebUI. Reextracao automatica bloqueada."
fi

# Não executar como root binários graváveis por um app Android.
if [ -z "$LOCAL" ] && [ "$OFFICIAL" = 0 ] && ! "${ADB[@]}" shell 'su -c "command -v curl"' >/dev/null 2>&1; then
  url=$(cfg_get ROOTFS_URL)
  want=$(cfg_get ROOTFS_SHA256)
  [[ "$url" == https://*.tar.gz && "$want" =~ ^[0-9a-f]{64}$ ]] || dief "release sem URL HTTPS .tar.gz ou SHA256; use --local"
  command -v curl >/dev/null && command -v sha256sum >/dev/null || dief "instale curl e sha256sum no PC ou use --local"
  stage=$(mktemp -d "${TMPDIR:-/tmp}/rodin-download.XXXXXXXX")
  LOCAL="$stage/rootfs.tar.gz"
  trap 'rm -f -- "$stage/rootfs.tar.gz"; rmdir "$stage"' EXIT
  echo "install: Android sem curl; baixando e verificando a release no PC"
  curl -fsSL --retry 3 -o "$LOCAL" "$url" || dief "download no PC falhou"
  got=$(sha256sum "$LOCAL" | cut -d' ' -f1)
  [ "$got" = "$want" ] || dief "SHA256 da release nao confere"
fi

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

ensure_apk() { # pkg nome_arquivo url sha256
  local pkg=$1 name=$2 url=$3 sha=${4:-} file got
  file="$APPS/$name"
  if [ ! -f "$file" ] && [ -f "$ROOT/out/$name" ]; then
    mkdir -p "$APPS"; cp "$ROOT/out/$name" "$file"
  fi
  if [ ! -f "$file" ] && [ -n "$url" ] && command -v curl >/dev/null 2>&1; then
    echo "install: baixando $name do release..."
    mkdir -p "$APPS"
    if curl -fsSL --retry 3 -o "$file.part" "$url"; then
      if [ -n "$sha" ]; then
        got=$(sha256sum "$file.part" | cut -d' ' -f1)
        if [ "$got" != "$sha" ]; then
          rm -f "$file.part"; echo "install: aviso: SHA256 de $name nao confere; ignorado" >&2
        else mv -f "$file.part" "$file"; fi
      else mv -f "$file.part" "$file"; fi
    else rm -f "$file.part"; echo "install: aviso: nao baixei $name ($url)" >&2; fi
  fi
  install_apk "$pkg" "$file"
}

ensure_termux_bootstrap() {
  local out i=0
  out=$("${ADB[@]}" shell "su -c 'test -x /data/data/com.termux/files/usr/bin/login && echo ready || echo no'" 2>/dev/null | tr -d '\r' || true)
  case "$out" in
    *no*)
      echo "install: abrindo o Termux uma vez para extrair o bootstrap..."
      "${ADB[@]}" shell 'am start -n com.termux/.app.TermuxActivity >/dev/null 2>&1' || true
      while [ "$i" -lt 30 ]; do
        sleep 1; i=$((i+1))
        out=$("${ADB[@]}" shell "su -c 'test -x /data/data/com.termux/files/usr/bin/login && echo ready || echo no'" 2>/dev/null | tr -d '\r' || true)
        case "$out" in *ready*) echo "install: bootstrap do Termux pronto"; return 0 ;; esac
      done
      echo "install: aviso: bootstrap do Termux nao apareceu em 30s (abra o Termux no aparelho e rode de novo)" >&2
      ;;
  esac
  return 0
}

if [ "$NO_TERMUX" = 0 ]; then
  ensure_apk com.termux "termux-0.119.0-beta.3-arm64.apk" "$(cfg_get TERMUX_APK_URL)" "$(cfg_get TERMUX_APK_SHA256)"
  ensure_apk com.termux.api "termux-api-0.54.1.apk" "$(cfg_get TERMUX_API_APK_URL)" "$(cfg_get TERMUX_API_APK_SHA256)"
  ensure_apk com.termux.styling "termux-styling-0.32.1.apk" "$(cfg_get TERMUX_STYLING_APK_URL)" "$(cfg_get TERMUX_STYLING_APK_SHA256)"
  ensure_termux_bootstrap
fi

PUSHED_MODULE=0
if [ "$NO_MODULE" = 0 ]; then
  if [ -z "$MODULE_ZIP" ]; then
    for _z in "$ROOT"/out/ArchLinux-Lite-v*.zip "$ROOT"/out/ArchLinux-Full-v*.zip; do
      [ -f "$_z" ] || continue
      MODULE_ZIP="$_z"; break
    done
  fi
  if [ -n "$MODULE_ZIP" ]; then
    [ -f "$MODULE_ZIP" ] || dief "zip do modulo nao existe: $MODULE_ZIP"
    MZIP_NAME=$(basename "$MODULE_ZIP")
    "${ADB[@]}" push "$MODULE_ZIP" "/data/local/tmp/$MZIP_NAME" >/dev/null
    "${ADB[@]}" shell "su -c 'K=/data/adb/ksud; [ -x \$K ] || K=/data/adb/ksu/bin/ksud; \$K module install /data/local/tmp/$MZIP_NAME'" || dief "ksud module install falhou"
    echo "install: modulo instalado via ksud (sideload $MZIP_NAME)"
    if ! "${ADB[@]}" shell 'su -c "test -x /data/adb/modules/ArchLinux/bin/arch-install"'; then
      echo "install: ksud instalou em modules_update (aplica no boot); copiando module/ArchLinux para uso imediato sem reboot"
      [ -d "$MODULE" ] || dief "modulo nao encontrado em $MODULE"
      "${ADB[@]}" push "$MODULE" /data/local/tmp/ >/dev/null
      PUSHED_MODULE=1
    fi
  else
    [ -d "$MODULE" ] || dief "modulo nao encontrado em $MODULE"
    "${ADB[@]}" push "$MODULE" /data/local/tmp/ >/dev/null
    PUSHED_MODULE=1
  fi
fi

LOCAL_DEVICE=""
if [ -n "$LOCAL" ]; then
  [ -f "$LOCAL" ] || dief "tarball local nao existe: $LOCAL"
  case "$LOCAL" in
    *.gz|*.tgz) ext=tar.gz ;;
    *.zst|*.zstd) ext=tar.zst ;;
    *) ext=tar ;;
  esac
  LOCAL_DEVICE=/data/local/tmp/rootfs-local.$ext
  "${ADB[@]}" push "$LOCAL" "$LOCAL_DEVICE" >/dev/null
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

if [ "$NO_TERMUX" = 0 ]; then
  "${ADB[@]}" shell "su -c 'sh $AINST termux'" || dief "wrapper do Termux nao aplicado"
fi

IP=$("${ADB[@]}" shell 'ip -4 route get 1.1.1.1' 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' | tr -d '\r')
echo
echo "Pronto. Verificacao: bash pc/verify.sh --serial $SERIAL"
if [ -n "$IP" ]; then
  echo "SSH: ssh -p 2222 -i $KEY root@$IP"
else
  echo "SSH: ssh -p 2222 -i $KEY root@<ip-do-aparelho>"
fi

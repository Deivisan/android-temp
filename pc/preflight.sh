#!/usr/bin/env bash
# preflight.sh — diagnostico SOMENTE LEITURA do aparelho antes de instalar.
# Nao altera nada (nao escreve arquivo, nao instala, nao reinicia, nao apaga).
# uso: preflight.sh [--serial SERIAL] [--with-termux]
set -uo pipefail
SERIAL=""; WITH_TERMUX=0
while [ $# -gt 0 ]; do
  case "$1" in
    --with-termux) WITH_TERMUX=1; shift ;;
    --serial) SERIAL=${2:-}; shift 2 ;;
    -h|--help) echo "uso: preflight.sh [--serial SERIAL] [--with-termux]"; exit 0 ;;
    *) echo "preflight: opcao desconhecida: $1" >&2; exit 2 ;;
  esac
done
command -v adb >/dev/null 2>&1 || { echo "preflight: adb nao encontrado no PATH" >&2; exit 2; }
if [ -n "$SERIAL" ]; then
  STATE=$(adb devices | awk -v s="$SERIAL" 'NR>1 && $1==s {print $2; exit}')
  [ "$STATE" = device ] || { echo "preflight: aparelho $SERIAL nao esta pronto (estado: ${STATE:-ausente})" >&2; exit 2; }
  ADB=(adb -s "$SERIAL")
else
  S=$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')
  [ -n "$S" ] || { echo "preflight: nenhum aparelho em estado device no adb" >&2; exit 2; }
  ADB=(adb -s "$S"); SERIAL=$S
fi
echo "preflight: aparelho $SERIAL (somente leitura — nada sera alterado)"
WARN=0; FAIL=0
ok()   { echo "  [ ok   ] $*"; }
warn() { echo "  [ aviso] $*"; WARN=$((WARN+1)); }
fail() { echo "  [ FALHA] $*"; FAIL=$((FAIL+1)); }
sh1()  { "${ADB[@]}" shell "$1" 2>&1 | tr -d '\r'; }
proot(){ "${ADB[@]}" shell "su -c '$1'" 2>&1 | tr -d '\r'; }

echo "== aparelho =="
DEV=$(sh1 'getprop ro.product.device'); MODEL=$(sh1 'getprop ro.product.model')
REL=$(sh1 'getprop ro.build.version.release'); SDK=$(sh1 'getprop ro.build.version.sdk')
BUILD=$(sh1 'getprop ro.build.display.id'); KERN=$(sh1 'uname -r'); ARCH=$(sh1 'uname -m')
echo "  device=$DEV model=$MODEL android=$REL (sdk $SDK) build=$BUILD"
echo "  kernel=$KERN arch=$ARCH"
case "$DEV" in rodin) ok "aparelho rodin (alvo testado)";; *) warn "device '$DEV' nao e rodin — o pacote foi medido so no rodin/Android 17";; esac
case "$ARCH" in aarch64) ok "arquitetura aarch64";; *) fail "arquitetura '$ARCH' (esperado aarch64)";; esac
case "$REL" in 17) ok "Android 17 (versao testada)";; *) warn "Android $REL (testado so no 17) — prossiga com cautela e leia o relatorio";; esac

echo "== root / KernelSU =="
SUID=$(proot 'id' || true)
case "$SUID" in *uid=0*) ok "su ativo: $SUID";; *) fail "sem root via su (autorize o popup do gerenciador; saida: $SUID)";; esac
KS=""
for p in /data/adb/ksud /data/adb/ksu/bin/ksud; do
  R=$(proot "test -x $p && echo sim" || true)
  if [ "$R" = sim ]; then KS=$p; break; fi
done
if [ -n "$KS" ]; then
  KV=$(proot "$KS --version 2>&1 | head -1" || true)
  ok "ksud em $KS ($KV)"
else
  fail "ksud nao encontrado em /data/adb/ksud nem /data/adb/ksu/bin/ksud (gerenciador KernelSU Next/BakaSU ativo?)"
fi
PKGS=$(sh1 'pm list packages' | grep -i -E 'ksu|kernelsu|baka' | sed 's/^package://' | tr '\n' ' ')
if [ -n "$PKGS" ]; then ok "gerenciador instalado: $PKGS"; else warn "nenhum pacote de gerenciador KernelSU/BakaSU listado (root pode vir de outro gerenciador)"; fi
for pkg in $PKGS; do
  VN=$(sh1 "dumpsys package $pkg | grep -m1 versionName" | sed 's/.*versionName=//')
  [ -n "$VN" ] && echo "  [ info ] $pkg versionName=$VN"
done
SEL=$(sh1 'getenforce')
echo "  [ info ] SELinux global: $SEL"
SH=$(proot 'ksud feature get selinux_hide 2>/dev/null | tr "\n" " "' || true)
case "$SH" in
  *disabled*|*"Value: 0"*) ok "selinux_hide desligado (evita crash de zygote/panic: KSU-Next #1735, KSU #4093, BakaSU #634)" ;;
  *enabled*|*"Value: 1"*) warn "selinux_hide LIGADO: causa conhecida de crash de zygote/panic com SUSFS antigo (#1735/#4093/#634). Desligue antes: ksud feature set selinux_hide 0 && ksud feature save" ;;
esac
echo "  [ info ] se o kernel tiver SUSFS v2.4.0 antigo (sem MR 28), NUNCA rode 'ksud sepolicy apply' em runtime; o pacote nao faz isso (so post-fs-data no boot)."
SUS=$(proot 'grep -m1 -i susfs /proc/version 2>/dev/null || true' || true)
[ -n "$SUS" ] && echo "  [ info ] SUSFS em /proc/version: $SUS"

echo "== espaco em /data =="
FREEK=$(sh1 'df -k /data' | awk 'NR==2{print $4}' | tr -dc '0-9')
FREEK=${FREEK:-0}
FREEH=$(( FREEK / 1024 / 1024 ))
if [ "$FREEK" -ge 5242880 ]; then ok "livre em /data: ${FREEH} GB (>= 5 GB)"; else fail "livre em /data: ${FREEH} GB (minimo 5 GB)"; fi

echo "== ferramentas do aparelho (usadas pelo motor) =="
MISS=""
for b in curl tar gzip chroot sha256sum pm am; do
  R=$(sh1 "command -v $b >/dev/null 2>&1 && echo sim || echo nao" | tail -1)
  [ "$R" = sim ] || MISS="$MISS $b"
done
if [ -z "$MISS" ]; then ok "curl/tar/gzip/chroot/sha256sum/pm/am presentes"; else warn "comandos ausentes no PATH do aparelho:$MISS"; fi
BIND=$(sh1 'ls /dev/binderfs >/dev/null 2>&1 && echo sim || echo nao' | tail -1)
[ "$BIND" = sim ] && ok "/dev/binderfs presente" || warn "/dev/binderfs ausente (bind do binder no chroot pode falhar)"

if [ "$WITH_TERMUX" = 1 ]; then
echo "== Termux opcional =="
TX=$(sh1 'pm list packages' | grep -c '^package:com.termux$' || true)
[ "${TX:-0}" = 1 ] && ok "com.termux instalado" || warn "com.termux nao instalado (o install.sh instala o APK da release)"
TINFO=$(proot 'T=/data/data/com.termux; if [ -d $T ]; then echo dir=ok; else echo dir=nao; fi; [ -x $T/files/usr/bin/login ] && echo bootstrap=ok || echo bootstrap=nao; if [ -L $T/files/home/.termux/shell ]; then echo shell=symlink; elif [ -f $T/files/home/.termux/shell ]; then echo shell=arquivo:$(stat -c %a $T/files/home/.termux/shell); elif [ -e $T/files/home/.termux/shell ]; then echo shell=outro; else echo shell=nenhum; fi; [ -f $T/files/home/.hushlogin ] && echo hushlogin=sim || echo hushlogin=nao; echo uid=$(stat -c %u $T 2>/dev/null); echo owner_files=$(stat -c %u $T/files 2>/dev/null)' || true)
printf '%s\n' "$TINFO" | sed 's/^/  [ info ] /'
case "$TINFO" in *dir=nao*) warn "Termux sem dados (/data/data/com.termux ausente) — sera preciso abrir o Termux uma vez";; *bootstrap=ok*) ok "bootstrap do Termux ja extraido (sera preservado; so o login shell troca)";; *dir=ok*) warn "Termux existe sem bootstrap completo: o install.sh abre o app uma vez para extrair";; esac
OWN_OK=$(printf '%s\n' "$TINFO" | awk -F= '/^uid=/{u=$2} /^owner_files=/{o=$2} END{if(u!="" && o==u) print "sim"; else print "nao"}')
case "$OWN_OK" in sim) ok "dono de files == dono do app";; *) warn "files nao pertence ao uid do app (pode dar bootstrap error 403; arch-install termux corrige com chown -R)";; esac
case "$TINFO" in *shell=symlink*) warn "~/.termux/shell e symlink (chsh); arch-install termux remove o link antes de escrever (nao sobrescreve o alvo)";; esac

fi
echo "== estado atual do Arch/modulo =="
sh1 'su -c "test -d /data/arch && echo arch=sim || echo arch=nao"' | tail -1 | sed 's/^/  [ info ] /'
MODV=$(proot 'sed -n s/^version=//p /data/adb/modules/ArchLinux/module.prop 2>/dev/null' || true)
[ -n "$MODV" ] && echo "  [ info ] modulo ArchLinux instalado: versao $MODV" || echo "  [ info ] modulo ArchLinux nao instalado"
ST=$(proot 'cat /data/local/tmp/arch-install.status 2>/dev/null | tr "\n" " "' || true)
[ -n "$ST" ] && echo "  [ info ] status do motor: $ST"
E=$(proot 'test -e /data/adb/arch-enter && echo sim' || true)
[ "$E" = sim ] && echo "  [ info ] atalho /data/adb/arch-enter ja existe"

echo
echo "preflight: resumo avisos=$WARN falhas=$FAIL"
if [ "$FAIL" = 0 ]; then echo "preflight: OK para instalar (somente leitura; nada foi alterado)"; exit 0; else echo "preflight: BLOQUEADO — resolva as FALHAS acima antes de instalar"; exit 1; fi
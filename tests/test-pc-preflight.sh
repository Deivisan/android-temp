#!/bin/bash
# Teste offline do pc/preflight.sh (somente leitura) com adb falso.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=$PWD
T=$(mktemp -d "${TMPDIR:-/tmp}/test-pc-preflight.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM
mkdir -p "$T/bin"
cat > "$T/bin/adb" <<'X'
#!/bin/bash
if [ "${1:-}" = -s ]; then shift 2; fi
cmd=${1:-}; shift || true
case "$cmd" in
  devices) echo "List of devices attached"; printf '5T5LX8MJAMKZMZE6\tdevice\n' ;;
  shell)
    arg="$*"
    case "$arg" in
      *"getprop ro.product.device"*) echo "rodin" ;;
      *"getprop ro.product.model"*) echo "POCO X7 Pro" ;;
      *"getprop ro.build.version.release"*) echo "${FAKE_REL:-17}" ;;
      *"getprop ro.build.version.sdk"*) echo "37" ;;
      *"getprop ro.build.display.id"*) echo "CP2A.260605.016" ;;
      *"uname -r"*) echo "6.6.166-4k" ;;
      *"uname -m"*) echo "aarch64" ;;
      *"su -c 'id'"*)
        if [ "${FAKE_NO_SU:-0}" = 1 ]; then echo "su: permission denied"; else echo "uid=0(root) gid=0(root)"; fi ;;
      *"su -c 'test -x /data/adb/ksud"*) echo "sim" ;;
      *"su -c '/data/adb/ksud --version"*) echo "ksud 3.4.2-414-g020e3080" ;;
      *"pm list packages"*) printf 'package:com.termux\npackage:com.rifsxd.ksunext\n' ;;
      *"dumpsys package"*) echo "    versionName=3.4.2-414-g020e3080" ;;
      *"getenforce"*) echo "Permissive" ;;
      *"su -c 'grep -m1 -i susfs /proc/version"*) echo "" ;;
      *"df -k /data"*) printf 'Filesystem 1K-blocks Used Available Use%% Mounted on\n/dev/block/dm-59 400000000 1000 390000000 1%% /data\n' ;;
      *"command -v curl"*) echo "sim" ;;
      *"ls /dev/binderfs"*) echo "sim" ;;
      *"su -c 'T=/data/data/com.termux"*)
        printf 'dir=ok\nbootstrap=ok\nshell=arquivo:2755\nhushlogin=sim\nuid=10399\nowner_files=10399\n' ;;
      *"su -c \"test -d /data/arch"*) echo "arch=nao" ;;
      *"su -c 'sed -n s/^version=//p /data/adb/modules"*) echo "" ;;
      *"su -c 'cat /data/local/tmp/arch-install.status"*) echo "" ;;
      *"su -c 'test -e /data/adb/arch-enter"*) echo "" ;;
      *) echo "" ;;
    esac ;;
esac
exit 0
X
chmod 755 "$T/bin/adb"
export PATH="$T/bin:$PATH"

out=$(bash "$REPO/pc/preflight.sh" --serial 5T5LX8MJAMKZMZE6 2>&1); rc=$?
[ "$rc" = 0 ]
printf '%s\n' "$out" | grep -q 'preflight: OK para instalar'
printf '%s\n' "$out" | grep -q 'aparelho rodin'
printf '%s\n' "$out" | grep -q 'su ativo: uid=0'
printf '%s\n' "$out" | grep -q 'ksud em /data/adb/ksud'
if grep -q 'bootstrap do Termux' <<< "$out"; then echo 'FAIL: Termux não solicitado'; exit 1; fi
extra=$(bash "$REPO/pc/preflight.sh" --with-termux --serial 5T5LX8MJAMKZMZE6)
grep -q 'bootstrap do Termux ja extraido' <<< "$extra"
printf '%s\n' "$out" | grep -q 'somente leitura'

# aviso: Android diferente de 17 nao bloqueia, mas avisa
out=$(FAKE_REL=16 bash "$REPO/pc/preflight.sh" --serial 5T5LX8MJAMKZMZE6 2>&1); rc=$?
[ "$rc" = 0 ]
printf '%s\n' "$out" | grep -q 'Android 16 (testado so no 17)'

# falha: sem su -> exit 1 e bloqueado
set +e
out=$(FAKE_NO_SU=1 bash "$REPO/pc/preflight.sh" --serial 5T5LX8MJAMKZMZE6 2>&1); rc=$?
set -e
[ "$rc" != 0 ]
printf '%s\n' "$out" | grep -q 'preflight: BLOQUEADO'
echo "PASS: pc/preflight.sh (adb fake: somente leitura, avisos, bloqueio sem root)"
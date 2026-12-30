#!/bin/bash
# Teste offline do pc/verify.sh com adb falso.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=$PWD
T=$(mktemp -d "${TMPDIR:-/tmp}/test-pc-verify.XXXXXX")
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
      *"su -c 'id'"*) echo "uid=0(root) gid=0(root)" ;;
      *"archctl doctor"*)
        if [ "${FAKE_VERIFY_BAD:-0}" = 1 ]; then echo "  falhas=2"; echo "  VEREDITO: problemas"; else echo "  ok=31  montados=0  avisos=0  falhas=0"; echo "  VEREDITO: tudo certo"; fi ;;
      *"archive-doctor"*) echo "falhas=0" ;;
      *"arch-enter -c \"id\""*) echo "uid=0(root) gid=0(root) groups=0(root) context=u:r:ksu:s0" ;;
      *"hostname"*) echo "KAZUMA" ;;
      *"arch-install.status"*) if [ "${FAKE_IDLE:-0}" = 1 ]; then echo stage=idle; echo rc=0; exit; fi; printf 'stage=done\npct=100\nmsg=ok\nrc=0\n' ;;
      *"test -x /data/arch/usr/bin/zsh"*"test -x /data/arch/root/.local/bin/OpenCode-Rodin"*"test -e /data/arch/root/.local/bin/opencode"*) echo sim ;;
      *".termux/shell"*) if [ "${FAKE_NO_TERMUX:-0}" = 1 ]; then echo nao; else echo sim; fi ;;
      *"arch-sshd status"*) echo "arch-sshd: RODANDO (pid 55)"; if [ "${FAKE_NO_LISTEN:-0}" = 1 ]; then echo 'porta 2222: nao encontrada'; else echo 'porta 2222: ESCUTANDO'; fi ;;
      *"getenforce"*) echo "Permissive" ;;
      *) echo ok ;;
    esac ;;
esac
exit 0
X
chmod 755 "$T/bin/adb"
export PATH="$T/bin:$PATH"
out=$(bash "$REPO/pc/verify.sh" --serial 5T5LX8MJAMKZMZE6 2>&1)
printf '%s\n' "$out" | grep -q 'verify: PASS'
printf '%s\n' "$out" | grep -q 'falhas=0'
printf '%s\n' "$out" | grep -q 'SELinux: Permissive'
echo "$out" | grep -qF '[ FALHA]' && { echo "FAIL: nao deveria ter falha"; exit 1; } || true
set +e
out=$(FAKE_VERIFY_BAD=1 bash "$REPO/pc/verify.sh" --serial 5T5LX8MJAMKZMZE6 2>&1); rc=$?
set -e
[ "$rc" != 0 ]
printf '%s\n' "$out" | grep -q 'verify: FALHOU'
if FAKE_NO_LISTEN=1 bash "$REPO/pc/verify.sh" >/dev/null; then echo "FAIL: aceitou porta sem listener"; exit 1; fi
if FAKE_IDLE=1 bash "$REPO/pc/verify.sh" >/dev/null; then echo "FAIL: aceitou instalacao sem done"; exit 1; fi
out=$(FAKE_IDLE=1 bash "$REPO/pc/verify.sh" --health)
grep -q 'saude atual' <<< "$out"
FAKE_NO_TERMUX=1 bash "$REPO/pc/verify.sh" >/dev/null
if FAKE_NO_TERMUX=1 bash "$REPO/pc/verify.sh" --with-termux >/dev/null; then echo "FAIL: integração solicitada não foi verificada"; exit 1; fi
echo "PASS: pc/verify.sh (adb fake: tudo verde + falha detectada)"

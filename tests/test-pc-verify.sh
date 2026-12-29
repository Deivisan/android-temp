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
      *"arch-install.status"*) printf 'stage=done\npct=100\nmsg=ok\nrc=0\n' ;;
      *"test -x /data/arch/usr/bin/zsh"*"test -x /data/arch/root/.local/bin/OpenCode-Rodin"*"test -e /data/arch/root/.local/bin/opencode"*) echo sim ;;
      *".termux/shell"*) echo sim ;;
      *"arch-sshd status"*) echo "rodando (porta 2222)" ;;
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
echo "PASS: pc/verify.sh (adb fake: tudo verde + falha detectada)"

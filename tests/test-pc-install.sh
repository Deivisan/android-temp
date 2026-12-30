#!/bin/bash
# Teste offline dos scripts de PC (install.sh/uninstall.sh) com adb falso.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=$PWD
T=$(mktemp -d "${TMPDIR:-/tmp}/test-pc-install.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM
mkdir -p "$T/bin" "$T/home" "$T/pkg/apps" "$T/pkg/module"
cp "$REPO/pc/install.sh" "$REPO/pc/uninstall.sh" "$T/pkg/"
cp -a "$REPO/module/ArchLinux" "$T/pkg/module/"
for f in termux-0.119.0-beta.3-arm64.apk termux-api-0.54.1.apk termux-styling-0.32.1.apk; do
  echo fake > "$T/pkg/apps/$f"
done

cat > "$T/bin/adb" <<'X'
#!/bin/bash
echo "adb $*" >> "$ADB_LOG"
if [ "${1:-}" = -s ]; then shift 2; fi
cmd=${1:-}; shift || true
case "$cmd" in
  devices)
    echo "List of devices attached"
    case "${FAKE_ADB_MODE:-ok}" in
      ok) printf '5T5LX8MJAMKZMZE6\tdevice\n' ;;
      unauth) printf '5T5LX8MJAMKZMZE6\tunauthorized\n' ;;
      none) ;;
    esac
    exit 0 ;;
  install)
    if [ "${FAKE_SIG_MISMATCH:-0}" = 1 ]; then
      echo "Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE: signatures do not match]"
      exit 1
    fi
    echo Success; exit 0 ;;
  push) echo pushed; exit 0 ;;
  shell)
    arg="$*"
    case "$arg" in
      *"command -v curl"*) exit "${NO_CURL:-0}" ;;
      *"su -c id"*) echo "uid=0(root) gid=0(root)"; exit 0 ;;
      *"pm list packages"*)
        echo "package:com.android.chrome"
        [ "${FAKE_TERMUX_PRESENT:-0}" = 1 ] && echo "package:com.termux"
        exit 0 ;;
      *"ip -4 route get"*) echo "1.1.1.1 via 192.168.25.1 dev wlan0  src 192.168.25.4  uid 0"; exit 0 ;;
      *"arch-install install"*) echo "arch-install: instalacao concluida (stage=done rc=0)"; exit 0 ;;
      *"arch-install termux"*) echo "arch-install: wrapper do Termux ok"; exit 0 ;;
      *"ksud module install"*) echo "module installed"; exit 0 ;;
      *"test -x /data/adb/modules"*) exit "${FAKE_NO_LIVE_MODULE:-0}" ;;
      *) echo ok; exit 0 ;;
    esac ;;
esac
exit 0
X
chmod 755 "$T/bin/adb"

export PATH="$T/bin:$PATH" ADB_LOG="$T/adb.log" HOME="$T/home"
LOG="$T/adb.log"

# (a) fluxo feliz offline (--local)
: > "$LOG"
echo tarball > "$T/rootfs.tar.gz"
out=$(bash "$T/pkg/install.sh" --local "$T/rootfs.tar.gz" 2>&1)
if grep -Eq "install -r|arch-install termux|com.termux" "$LOG"; then echo "FAIL: sideload padrão"; exit 1; fi
out=$(bash "$T/pkg/install.sh" --with-termux --local "$T/rootfs.tar.gz" 2>&1)
grep -q 'push .*module/ArchLinux /data/local/tmp/' "$LOG"
grep -q -- '--module-from /data/local/tmp/ArchLinux --pubkey /data/local/tmp/rodin_arch.pub' "$LOG"
grep -q -- '--source local /data/local/tmp/rootfs-local.tar.gz' "$LOG"
grep -q 'push .*rootfs.tar.gz /data/local/tmp/rootfs-local.tar' "$LOG"
[ -f "$T/home/.ssh/rodin_arch" ] && [ -f "$T/home/.ssh/rodin_arch.pub" ]
[ "$(stat -c %a "$T/home/.ssh/rodin_arch")" = 600 ]
grep -q 'install -r .*termux-0.119.0-beta.3-arm64.apk' "$LOG"
grep -q 'install -r .*termux-api-0.54.1.apk' "$LOG"
grep -q 'install -r .*termux-styling-0.32.1.apk' "$LOG"
grep -q 'arch-install termux' "$LOG"
echo "$out" | grep -q 'ssh -p 2222 -i .*root@192.168.25.4'

# ColorOS sem curl: PC verifica o hash antes de enviar a release.
cat > "$T/bin/curl" <<'X'
#!/bin/bash
while [ "$1" != -o ]; do shift || exit 1; done
echo "${PAYLOAD:-tarball}" > "$2"
X
chmod +x "$T/bin/curl"
cfg="$T/pkg/module/ArchLinux/config.env"
sed -i "s/^ROOTFS_SHA256=.*/ROOTFS_SHA256=$(sha256sum "$T/rootfs.tar.gz" | cut -d' ' -f1)/" "$cfg"
: > "$LOG"
NO_CURL=1 bash "$T/pkg/install.sh" --no-termux >/dev/null
grep -q -- '--source local /data/local/tmp/rootfs-local.tar.gz' "$LOG" || { echo 'FAIL: sem fallback PC'; exit 1; }
: > "$LOG"
if NO_CURL=1 PAYLOAD=corrupto bash "$T/pkg/install.sh" --no-termux >/dev/null 2>&1; then exit 1; fi
if grep -q 'push ' "$LOG"; then exit 1; fi

# (b) aparelho unauthorized -> exit 1, nada empurrado
: > "$LOG"
set +e
out=$(FAKE_ADB_MODE=unauth bash "$T/pkg/install.sh" 2>&1); rc=$?
set -e
[ "$rc" != 0 ]
echo "$out" | grep -qi 'unauthorized'
! grep -q ' install \|push ' "$LOG"

# (b2) devices vazio -> exit 1
: > "$LOG"
set +e
FAKE_ADB_MODE=none bash "$T/pkg/install.sh" >/dev/null 2>&1; rc=$?
set -e
[ "$rc" != 0 ]

# (c) termux ja presente -> ainda tenta install -r (update)
: > "$LOG"
FAKE_TERMUX_PRESENT=1 bash "$T/pkg/install.sh" --with-termux --local "$T/rootfs.tar.gz" >/dev/null 2>&1
grep -q 'install -r .*termux-0.119.0-beta.3-arm64.apk' "$LOG"

# (c2) assinatura diferente -> avisa e segue (exit 0)
: > "$LOG"
out=$(FAKE_SIG_MISMATCH=1 bash "$T/pkg/install.sh" --with-termux --local "$T/rootfs.tar.gz" 2>&1); rc=$?
[ "$rc" = 0 ]
echo "$out" | grep -qi 'outro canal'

# (d) --no-termux -> nenhum install
: > "$LOG"
bash "$T/pkg/install.sh" --no-termux --local "$T/rootfs.tar.gz" >/dev/null 2>&1
! grep -q ' install ' "$LOG"

if grep -q 'arch-install termux' "$LOG"; then echo 'FAIL: --no-termux executou wrapper'; exit 1; fi
# (e) --official -> --source official
: > "$LOG"
bash "$T/pkg/install.sh" --official >/dev/null 2>&1
grep -q -- '--source official' "$LOG"

# (e2) --module-zip -> sideload via ksud module install (sem --module-from)
: > "$LOG"
echo zipfake > "$T/mod.zip"
bash "$T/pkg/install.sh" --module-zip "$T/mod.zip" --local "$T/rootfs.tar.gz" >/dev/null 2>&1
grep -q 'push .*mod.zip /data/local/tmp/mod.zip' "$LOG"
grep -q 'module install /data/local/tmp/mod.zip' "$LOG"
! grep -q -- '--module-from' "$LOG"
grep -q 'sh /data/adb/modules/ArchLinux/bin/arch-install install --pubkey' "$LOG"

# (e3) --module-zip com live module ausente (so em modules_update) -> fallback module-from
: > "$LOG"
FAKE_NO_LIVE_MODULE=1 bash "$T/pkg/install.sh" --module-zip "$T/mod.zip" --local "$T/rootfs.tar.gz" >/dev/null 2>&1
grep -q 'module install /data/local/tmp/mod.zip' "$LOG"
grep -q 'push .*module/ArchLinux /data/local/tmp/' "$LOG"
grep -q -- '--module-from /data/local/tmp/ArchLinux' "$LOG"

# (f) sem su/root -> aborta
cat > "$T/bin/adb" <<'X'
#!/bin/bash
echo "adb $*" >> "$ADB_LOG"
if [ "${1:-}" = -s ]; then shift 2; fi
cmd=${1:-}
case "$cmd" in
  devices) echo "List of devices attached"; printf '5T5LX8MJAMKZMZE6\tdevice\n' ;;
  shell) echo "su: permission denied"; exit 1 ;;
esac
exit 0
X
chmod 755 "$T/bin/adb"
: > "$LOG"
set +e
bash "$T/pkg/install.sh" >/dev/null 2>&1; rc=$?
set -e
[ "$rc" != 0 ]

# restaura adb fake bom para o uninstall
cat > "$T/bin/adb" <<'X'
#!/bin/bash
echo "adb $*" >> "$ADB_LOG"
if [ "${1:-}" = -s ]; then shift 2; fi
cmd=${1:-}
case "$cmd" in
  devices) echo "List of devices attached"; printf '5T5LX8MJAMKZMZE6\tdevice\n' ;;
  shell) echo ok ;;
esac
exit 0
X
chmod 755 "$T/bin/adb"

# (g) uninstall --purge bloqueado, inclusive com --yes
: > "$LOG"
set +e
bash "$T/pkg/uninstall.sh" --purge </dev/null >/dev/null 2>&1; rc=$?
set -e
[ "$rc" != 0 ]
! grep -q 'rm -rf /data/arch' "$LOG"
: > "$LOG"
if bash "$T/pkg/uninstall.sh" --purge --yes >/dev/null 2>&1; then echo 'FAIL: permitiu purge'; exit 1; fi
bash "$T/pkg/uninstall.sh" >/dev/null
grep -q 'arch-install uninstall' "$LOG"
if grep -q 'rm -rf /data/arch' "$LOG"; then exit 1; fi
echo "PASS: pc/install.sh e uninstall.sh (adb fake: fluxo, unauthorized, update, --no-termux, --official, root, purge)"
#!/bin/bash
# Teste offline do bin/arch-install com fakes no PATH (nenhum mount/root real).
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=$PWD
T=$(mktemp -d "${TMPDIR:-/tmp}/test-arch-install.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM

mkdir -p "$T/bin" "$T/host/data/adb" "$T/tmp" "$T/log"
B=$T/bin

cat > "$B/id" <<'X'
#!/bin/bash
if [ "${1:-}" = -u ]; then echo 0; else exec /usr/bin/id "$@"; fi
X
cat > "$B/uname" <<'X'
#!/bin/bash
if [ "${1:-}" = -m ]; then echo aarch64; else exec /usr/bin/uname "$@"; fi
X
cat > "$B/df" <<'X'
#!/bin/bash
echo "Filesystem 1024-blocks Used Available Capacity Mounted on"
echo "fake 1 0 ${FAKE_FREE_KB:-104857600} 0% /"
X
cat > "$B/curl" <<'X'
#!/bin/bash
out=""
args=("$@")
i=0
while [ $i -lt ${#args[@]} ]; do
  if [ "${args[$i]}" = -o ]; then i=$((i+1)); out=${args[$i]}; fi
  i=$((i+1))
done
echo "curl $*" >> "$FAKE_LOG/curl.log"
[ "${FAKE_CURL_FAIL:-0}" = 1 ] && exit 22
cp "$FAKE_TAR" "$out"
X
cat > "$B/tar" <<'X'
#!/bin/bash
echo "tar $*" >> "$FAKE_LOG/tar.log"
C=.
while [ $# -gt 0 ]; do
  if [ "$1" = -C ]; then C=$2; shift 2; continue; fi
  shift
done
mkdir -p "$C"
# como root no aparelho, a re-extracao sobrescreve ate /etc/sudoers 440
chmod -R u+w "$C" 2>/dev/null || true
cp -a "$FAKE_TEMPLATE/." "$C/"
X
cat > "$B/chroot" <<'X'
#!/bin/bash
echo "chroot $*" >> "$FAKE_LOG/chroot.log"
exit 0
X
cat > "$B/ksud" <<'X'
#!/bin/bash
echo "ksud $*" >> "$FAKE_LOG/ksud.log"
exit 0
X
cat > "$B/pm" <<'X'
#!/bin/bash
echo "pm $*" >> "$FAKE_LOG/pm.log"
if [ "${1:-}" = install ] && [ -n "${FAKE_PM_MAKES_TERMUX:-}" ]; then
  mkdir -p "$FAKE_PM_MAKES_TERMUX"
fi
exit 0
X
cat > "$B/stat" <<'X'
#!/bin/bash
if [ "${1:-}" = -c ] && { [ "${2:-}" = %u ] || [ "${2:-}" = %g ]; }; then echo "${FAKE_TERMUX_UID:-10411}"; exit 0; fi
exec /usr/bin/stat "$@"
X
cat > "$B/umount" <<'X'
#!/bin/bash
echo "umount $*" >> "$FAKE_LOG/umount.log"
[ "${UM_MODE:-}" != fail ] || exit 1
if [ -n "${AI_MOUNTINFO:-}" ] && [ -z "${UM_MODE:-}" ]; then sed -i "\\| $2 |d" "$AI_MOUNTINFO"; fi
exit 0
X
cat > "$B/chown" <<'X'
#!/bin/bash
echo "chown $*" >> "$FAKE_LOG/chown.log"
exit 0
X
cat > "$B/chcon" <<'X'
#!/bin/bash
echo "chcon $*" >> "$FAKE_LOG/chcon.log"
exit 0
X
chmod 755 "$B"/*

# Template de rootfs que o tar fake "extrai" (ja adaptado, exceto os fixes que o adapt vai aplicar)
TPL=$T/template
mkdir -p "$TPL/etc/profile.d" "$TPL/etc/zsh" "$TPL/etc/ssh/sshd_config.d" \
         "$TPL/usr/bin" "$TPL/usr/share/zoneinfo/America" "$TPL/root/.local/bin" \
         "$TPL/root" "$TPL/var/tmp"
for b in zsh sshd git sudo curl eza bat fd fzf zoxide rg hostname; do touch "$TPL/usr/bin/$b"; chmod 755 "$TPL/usr/bin/$b"; done
printf '[options]\nCheckSpace\n#DisableSandboxFilesystem\nDownloadUser = alpm\n' > "$TPL/etc/pacman.conf"
ln -sf /run/systemd/resolve/resolv.conf "$TPL/etc/resolv.conf"
printf '127.0.0.1 localhost\n' > "$TPL/etc/hosts"
echo 'root:x:0:0::/root:/bin/bash' > "$TPL/etc/passwd"
printf 'root::19000:0:99999:7:::\n' > "$TPL/etc/shadow"
printf '#!/bin/sh\n' > "$TPL/root/.gitconfig"
echo 'name=root' > "$TPL/root/.gitconfig"
echo '%wheel ALL=(ALL:ALL) ALL' > "$TPL/etc/sudoers"
touch "$TPL/etc/ssh/ssh_host_ed25519_key"
touch "$TPL/usr/share/zoneinfo/America/Bahia"
printf 'case $( /usr/bin/tty ) in\n' > "$TPL/etc/profile.d/gpm.sh"
printf "emulate sh -c 'source /etc/profile'\n" > "$TPL/etc/zsh/zprofile"
printf '#!/bin/sh\necho fake\n' > "$TPL/root/.local/bin/OpenCode-Rodin"
chmod 755 "$TPL/root/.local/bin/OpenCode-Rodin"
ln -sf OpenCode-Rodin "$TPL/root/.local/bin/opencode"

FAKE_TAR=$T/rootfs.tar.zst
printf 'rootfstarball' > "$FAKE_TAR"
SHA=$(sha256sum "$FAKE_TAR" | awk '{print $1}')

# modulo fake com adapt real + archctl/arch-sshd fake
MOD=$T/mod
mkdir -p "$MOD/bin"
cp "$REPO/module/ArchLinux/bin/adapt" "$MOD/bin/adapt"
cp -a "$REPO/module/ArchLinux/share" "$MOD/share"
cat > "$MOD/bin/archctl" <<'X'
#!/bin/bash
echo "archctl $*" >> "$FAKE_LOG/archctl.log"
[ "${FAIL_REPAIR:-0}" != 1 ] || exit 1
exit 0
X
cat > "$MOD/bin/arch-sshd" <<'X'
#!/bin/bash
echo "arch-sshd $*" >> "$FAKE_LOG/sshd.log"
exit 0
X
chmod 755 "$MOD/bin"/*
cat > "$T/config.env" <<X
ROOTFS_URL=https://example.invalid/rootfs.tar.zst
ROOTFS_SHA256=$SHA
OFFICIAL_ROOTFS_URL=https://example.invalid/official.tar.gz
OPENCODE_URL=https://example.invalid/opencode.tar.gz
OPENCODE_SHA256=0000000000000000000000000000000000000000000000000000000000000000
X

export PATH="$B:$PATH"
export FAKE_LOG="$T/log" FAKE_TAR FAKE_TEMPLATE="$TPL" FAKE_FREE_KB=104857600
export AI_ROOT="$T/root" AI_TMP="$T/tmp" AI_MODDIR="$MOD" AI_CONFIG="$T/config.env"
export AI_HOST="$T/host" AI_ADB="$T/host/data/adb" AI_TARGET_MODDIR="$T/host/data/adb/modules/ArchLinux"
export AI_KSUD="$T/host/data/adb/ksud" AI_TERMUX_DIR="$T/termux"
ENGINE="$REPO/module/ArchLinux/bin/arch-install"
status_field() { sed -n "s/^$1=//p" "$AI_TMP/arch-install.status" 2>/dev/null | tail -1; }

cp "$AI_CONFIG" "$T/full.env"
printf 'OFFLINE=1\nTERMUX_APK_URL=https://example.invalid/base.apk\nTERMUX_APK_SHA256=%s\n' "$SHA" >> "$T/full.env"
mkdir "$MOD/payload"
full() { AI_CONFIG="$T/full.env" AI_ROOT="$T/offline" sh "$ENGINE" install; }
if full >/dev/null 2>&1; then echo 'FAIL: Full sem payload usou rede'; exit 1; fi
echo bad > "$MOD/payload/rootfs.tar.gz"
if full >/dev/null 2>&1; then echo 'FAIL: Full aceitou corrupcao'; exit 1; fi
cp "$FAKE_TAR" "$MOD/payload/rootfs.tar.gz"
if AI_CONFIG="$T/config.env" AI_ROOT="$T/truncated" sh "$ENGINE" install >/dev/null 2>&1; then
  echo 'FAIL: Full com config truncado usou rede'; exit 1
fi
for mode in missing corrupt; do
  if [ "$mode" = corrupt ]; then echo BAD > "$MOD/payload/termux.apk"; fi
  if AI_CONFIG="$T/full.env" AI_TERMUX_DIR="$T/bad-app" FAKE_PM_MAKES_TERMUX="$T/bad-app" sh "$ENGINE" termux >/dev/null 2>&1; then
    echo "FAIL: APK $mode aceito"; exit 1
  fi
  test ! -s "$T/log/pm.log"
done
cp "$FAKE_TAR" "$MOD/payload/termux.apk"
FAKE_CURL_FAIL=1 full >/dev/null
AI_CONFIG="$T/full.env" AI_TERMUX_DIR="$T/full-app" FAKE_PM_MAKES_TERMUX="$T/full-app" sh "$ENGINE" termux >/dev/null
test -f "$T/full-app/files/home/.termux/shell"
rm "$T/offline/usr/bin/hostname"
ARCH_ROOT="$T/offline" ADAPT_CONFIG="$T/full.env" sh "$MOD/bin/adapt" packages
test -x "$T/offline/usr/local/bin/hostname"
test ! -s "$T/log/curl.log"
test -f "$MOD/payload/rootfs.tar.gz"
test -f "$MOD/payload/termux.apk"
mv "$MOD/payload" "$T/finished-payload"
# (a) status antes: nao instalado
out=$(sh "$ENGINE" status --json)
echo "$out" | grep -q '"installed":false'

# O download oficial gzip precisa chegar ao tar como gzip.
if AI_ROOT="$T/unverified" sh "$ENGINE" install --source official >"$T/refused" 2>&1; then
  echo "FAIL: aceitou oficial sem hash"; exit 1
fi
grep -q OFFICIAL_ROOTFS_SHA256 "$T/refused"
[ ! -d "$T/unverified/usr" ]
echo "OFFICIAL_ROOTFS_SHA256=$SHA" >> "$T/config.env"
AI_ROOT="$T/official" sh "$ENGINE" install --source official >/dev/null
grep -q 'tar -xzpf .*arch-rootfs.tar.gz' "$T/log/tar.log" || { tail -1 "$T/log/tar.log"; exit 1; }
# Sem curl funcional: BusyBox só é aceitável com hash fixado no módulo.
mkdir -p "$AI_ADB/ksu/bin"
cat > "$AI_ADB/ksu/bin/busybox" <<'X'
#!/bin/sh
[ "$1" = wget ] && [ "$2" = -O ] || exit 1
cp "$FAKE_TAR" "$3"
X
chmod +x "$AI_ADB/ksu/bin/busybox"
FAKE_CURL_FAIL=1 AI_ROOT="$T/bb" sh "$ENGINE" install --source release >/dev/null || { echo 'FAIL: sem curl'; exit 1; }
[ -d "$T/bb/usr" ]
echo 'TERMUX_APK_URL=https://example.invalid/termux.apk' >> "$T/config.env"
if FAKE_PM_MAKES_TERMUX="$T/badapk" AI_TERMUX_DIR="$T/badapk" sh "$ENGINE" termux >/dev/null 2>&1; then echo 'FAIL: APK sem hash'; exit 1; fi
[ ! -e "$T/badapk" ]
echo "TERMUX_APK_SHA256=$SHA" >> "$T/config.env"
FAKE_CURL_FAIL=1 FAKE_PM_MAKES_TERMUX="$T/goodapk" AI_TERMUX_DIR="$T/goodapk" sh "$ENGINE" termux >/dev/null
[ -f "$T/goodapk/files/home/.termux/shell" ]
# (a) instala local
out=$(sh "$ENGINE" install --source local "$FAKE_TAR" 2>&1)
[ -d "$AI_ROOT/usr" ]
[ "$(status_field stage)" = done ]
[ "$(status_field rc)" = 0 ]
# adapt rodou: fixes aplicados
[ -f "$AI_ROOT/etc/resolv.conf" ] && [ ! -L "$AI_ROOT/etc/resolv.conf" ]
grep -q '^nameserver 1.1.1.1$' "$AI_ROOT/etc/resolv.conf"
grep -q '^DisableSandboxFilesystem$' "$AI_ROOT/etc/pacman.conf"
! grep -q '^CheckSpace$' "$AI_ROOT/etc/pacman.conf"
# repair + sshd chamados
[ -s "$T/log/archctl.log" ] && grep -q repair "$T/log/archctl.log"
[ -s "$T/log/sshd.log" ] && grep -q start "$T/log/sshd.log"
# lock removido
[ ! -d "$AI_TMP/arch-install.lock" ]
out=$(sh "$ENGINE" status --json)
echo "$out" | grep -q '"installed":true'
echo "$out" | grep -q '"state":"done"'

# (b) ja instalado sem --force -> exit 2, nada baixado
before=$( [ -f "$T/log/curl.log" ] && wc -l < "$T/log/curl.log" || echo 0)
set +e
sh "$ENGINE" install --source release >"$T/b.out" 2>"$T/b.err"
rc=$?
set -e
[ "$rc" = 2 ]
grep -qi 'ja instalado' "$T/b.err"
after=$( [ -f "$T/log/curl.log" ] && wc -l < "$T/log/curl.log" || echo 0)
[ "$before" = "$after" ]

# (c) --force reextrai por cima sem apagar dados
mkdir -p "$AI_ROOT/home/deivi"; echo precioso > "$AI_ROOT/home/deivi/nota"
sh "$ENGINE" install --source local "$FAKE_TAR" --force >/dev/null 2>&1
[ -f "$AI_ROOT/home/deivi/nota" ]

# (c2) --force com mounts do chroot ativos: desmonta antes de extrair (mais profundo primeiro)
mkdir -p "$AI_ROOT/usr" "$T/mi"
: > "$T/log/umount.log"
printf '1 0 0:1 / %s rw - tmpfs tmpfs rw\n2 1 0:1 / %s/dev rw - tmpfs tmpfs rw\n3 2 0:1 / %s/mnt/data-android rw - f2fs /dev/x rw\n' "$AI_ROOT" "$AI_ROOT" "$AI_ROOT" > "$T/mountinfo"
AI_MOUNTINFO="$T/mountinfo" sh "$ENGINE" install --source local "$FAKE_TAR" --force >/dev/null 2>&1
grep -q "umount -l $AI_ROOT/mnt/data-android" "$T/log/umount.log"
grep -q "umount -l $AI_ROOT/dev" "$T/log/umount.log"
! grep -q "umount -l $AI_ROOT$\|umount -l $AI_ROOT " "$T/log/umount.log"
first=$(head -1 "$T/log/umount.log")
case "$first" in *mnt/data-android*) ;; *) echo "FAIL ordem umount: $first"; exit 1 ;; esac

# Nenhuma extração se o mount continuou ativo ou a propagação é shared.
for mode in fail stale shared; do
  printf '7 0 0:1 / %s/dev rw %s - tmpfs tmpfs rw\n' "$AI_ROOT" "${mode}:2" > "$T/mountinfo"
  : > "$T/log/umount.log"
  count=$(wc -l < "$T/log/tar.log")
  if UM_MODE=$mode AI_MOUNTINFO="$T/mountinfo" sh "$ENGINE" install --source local "$FAKE_TAR" --force >/dev/null 2>&1; then
    echo "FAIL: extraiu com mount $mode"; exit 1
  fi
  [ "$count" = "$(wc -l < "$T/log/tar.log")" ]
  if [ "$mode" = shared ]; then [ ! -s "$T/log/umount.log" ]; fi
done
printf 'stage=idle\npct=0\nmsg=desinstalado\nrc=0\n' > "$AI_TMP/arch-install.status"
sh "$ENGINE" status --json | grep -q '"state":"idle"'
if FAIL_REPAIR=1 sh "$ENGINE" install --force --source local "$FAKE_TAR" >/dev/null 2>&1; then echo 'FAIL: repair falhou e retornou done'; exit 1; fi
[ "$(status_field stage)" = error ]
# (d) sha errado -> rc=1 e sem usr
rm -rf "$AI_ROOT"
cat > "$T/config-bad.env" <<X
ROOTFS_URL=https://example.invalid/rootfs.tar.zst
ROOTFS_SHA256=0000000000000000000000000000000000000000000000000000000000000000
X
set +e
AI_CONFIG="$T/config-bad.env" sh "$ENGINE" install --source release >"$T/d.out" 2>"$T/d.err"
rc=$?
set -e
[ "$rc" != 0 ]
[ ! -e "$AI_ROOT/usr" ]
[ "$(status_field rc)" = 1 ]

# (e) espaco insuficiente -> aborta antes de baixar
rm -rf "$AI_ROOT"
before=$( [ -f "$T/log/curl.log" ] && wc -l < "$T/log/curl.log" || echo 0)
set +e
AI_CONFIG="$T/config.env" FAKE_FREE_KB=1048576 sh "$ENGINE" install --source release >"$T/e.out" 2>"$T/e.err"
rc=$?
set -e
[ "$rc" != 0 ]
grep -qi 'espaco' "$T/e.err"
after=$( [ -f "$T/log/curl.log" ] && wc -l < "$T/log/curl.log" || echo 0)
[ "$before" = "$after" ]

# (f) lock: pid vivo -> exit 3; pid morto -> recupera
mkdir -p "$AI_TMP/arch-install.lock"; echo $$ > "$AI_TMP/arch-install.lock/pid"
set +e
AI_CONFIG="$T/config.env" sh "$ENGINE" install --source local "$FAKE_TAR" >"$T/f.out" 2>"$T/f.err"
rc=$?
set -e
[ "$rc" = 3 ]
grep -qi 'em andamento' "$T/f.err"
echo 999999 > "$AI_TMP/arch-install.lock/pid"
AI_CONFIG="$T/config.env" sh "$ENGINE" install --source local "$FAKE_TAR" >/dev/null 2>&1
[ -d "$AI_ROOT/usr" ]

# (h) key add
printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAItestkey tester@pc\n' > "$T/key.pub"
sh "$ENGINE" key add "$T/key.pub" >/dev/null
grep -q 'tester@pc' "$AI_ROOT/root/.ssh/authorized_keys"
[ ! -e "$AI_ROOT/home/deivi/.ssh/authorized_keys" ]
[ "$(stat -c %a "$AI_ROOT/root/.ssh/authorized_keys")" = 600 ]
# idempotente (nao duplica)
sh "$ENGINE" key add "$T/key.pub" >/dev/null
[ "$(grep -c 'tester@pc' "$AI_ROOT/root/.ssh/authorized_keys")" = 1 ]

# backup do shell existente: termux guarda shell.bak e uninstall restaura
rm -rf "$AI_TERMUX_DIR"; mkdir -p "$AI_TERMUX_DIR/files/home/.termux"
printf '#!/bin/sh\necho shell-original\n' > "$AI_TERMUX_DIR/files/home/.termux/shell"
chmod 755 "$AI_TERMUX_DIR/files/home/.termux/shell"
sh "$ENGINE" termux >/dev/null
[ -f "$AI_TERMUX_DIR/files/home/.termux/shell.bak" ]
grep -q arch-enter "$AI_TERMUX_DIR/files/home/.termux/shell"
mkdir -p "$AI_ROOT/usr"
sh "$ENGINE" uninstall >/dev/null
[ ! -e "$AI_TERMUX_DIR/files/home/.termux/shell.bak" ]
grep -q shell-original "$AI_TERMUX_DIR/files/home/.termux/shell"

# (g) termux: app instalado mas nunca aberto (sem files/home)
rm -rf "$AI_TERMUX_DIR"; mkdir -p "$AI_TERMUX_DIR"
# O contexto do app deve incluir as categorias MLS e nao seguir symlinks.
cat > "$B/ls" <<'X'
#!/bin/sh
if [ "$1" = -Zd ]; then echo "u:object_r:app_data_file:s0:c143,c257,c512,c768 $2"; else exec /bin/ls "$@"; fi
X
chmod +x "$B/ls"
sh "$ENGINE" termux >/dev/null
grep -Fx "chcon -Rh u:object_r:app_data_file:s0:c143,c257,c512,c768 $AI_TERMUX_DIR/files" "$FAKE_LOG/chcon.log" || { echo 'FAIL: contexto MLS'; exit 1; }
W="$AI_TERMUX_DIR/files/home/.termux/shell"
[ -f "$W" ] && [ -x "$W" ]
[ "$(stat -c %a "$W")" = 2755 ]
grep -q 'arch-enter' "$W"
[ -f "$AI_TERMUX_DIR/files/home/.hushlogin" ]
grep -q 'chown -R 10411:10411 .*files' "$T/log/chown.log"
# bootstrap existente: symlink do chsh nao pode ser seguido (nao sobrescreve alvo) nem apagado dado do usuario
rm -rf "$AI_TERMUX_DIR"; mkdir -p "$AI_TERMUX_DIR/files/home/.termux" "$AI_TERMUX_DIR/files/usr/bin"
echo IMPORTANTE > "$AI_TERMUX_DIR/files/home/userfile"
echo ALVO > "$AI_TERMUX_DIR/files/usr/bin/zsh"
ln -s /data/data/com.termux/files/usr/bin/zsh "$AI_TERMUX_DIR/files/home/.termux/shell"
sh "$ENGINE" termux >/dev/null
[ "$(cat "$AI_TERMUX_DIR/files/usr/bin/zsh")" = ALVO ]
[ "$(cat "$AI_TERMUX_DIR/files/home/userfile")" = IMPORTANTE ]
[ ! -L "$AI_TERMUX_DIR/files/home/.termux/shell" ] && [ -f "$AI_TERMUX_DIR/files/home/.termux/shell" ]
[ "$(stat -c %a "$AI_TERMUX_DIR/files/home/.termux/shell")" = 2755 ]
# idempotente
sh "$ENGINE" termux >/dev/null
# app ausente + --apk -> pm install e cria wrapper
rm -rf "$AI_TERMUX_DIR"
FAKE_PM_MAKES_TERMUX="$AI_TERMUX_DIR" sh "$ENGINE" termux --apk "$FAKE_TAR" >/dev/null
grep -q 'pm install -r' "$T/log/pm.log"
[ -f "$AI_TERMUX_DIR/files/home/.termux/shell" ]

# module-from
mkdir -p "$T/srcmod/bin" "$T/srcmod/webroot"
cp "$REPO/module/ArchLinux/module.prop" "$T/srcmod/module.prop"
cp "$REPO/module/ArchLinux/sepolicy.rule" "$T/srcmod/sepolicy.rule"
echo '#!/system/bin/sh' > "$T/srcmod/bin/arch-enter"; chmod 755 "$T/srcmod/bin/arch-enter"
echo x > "$T/srcmod/webroot/index.html"
sh "$ENGINE" install --source local "$FAKE_TAR" --force --module-from "$T/srcmod" >/dev/null 2>&1
[ -f "$AI_TARGET_MODDIR/module.prop" ]
[ -L "$AI_ADB/arch-enter" ]

# (i) uninstall
set +e
sh "$ENGINE" uninstall --purge >"$T/i.out" 2>"$T/i.err"
rc=$?
set -e
[ "$rc" != 0 ]
[ -d "$AI_ROOT" ]
[ -f "$AI_TERMUX_DIR/files/home/.termux/shell" ]
if sh "$ENGINE" uninstall --purge --yes >/dev/null 2>&1; then exit 1; fi
[ -d "$AI_ROOT" ]
sh "$ENGINE" uninstall >/dev/null
[ ! -e "$AI_TERMUX_DIR/files/home/.termux/shell" ]
[ ! -e "$AI_TARGET_MODDIR" ]
[ ! -e "$AI_ADB/arch-enter" ]

echo "PASS: arch-install (install local/force/sha/espaco/lock/key/termux/module/uninstall)"
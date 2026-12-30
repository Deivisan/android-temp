#!/bin/bash
# Teste isolado da política de mounts do módulo ArchLinux. Não monta nada real.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/archlinux-mounts.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM
mkdir -p "$T/module/bin" "$T/bin" "$T/root/usr" "$T/root/etc" "$T/host"/{dev/pts,dev/binderfs,sys/fs/selinux,system,apex,linkerconfig,vendor,storage/emulated/0,data}
cp "$REPO/module/ArchLinux/bin/archctl" "$T/module/bin/archctl"
cp "$REPO/module/ArchLinux/bin/arch-enter" "$T/module/bin/arch-enter"
: > "$T/mountinfo"

cat >"$T/bin/mount" <<'EOF'
#!/bin/bash
set -eu
[[ ${1:-} == --make-private || ${1:-} == --make-rprivate ]] && exit 0
pt=${@: -1}
printf 'mount %s\n' "$*" >>"$ARCH_TEST_MOUNT_LOG"
[[ ${ARCH_TEST_MOUNT_MODE:-ok} == ok ]] || exit 0
ft=tmpfs
case " $* " in *" -t overlay "*) ft=overlay ;; esac
printf '1 2 0:1 / %s rw - %s %s rw\n' "$pt" "$ft" "$ft" >>"$ARCH_TEST_MOUNTINFO"
EOF
cat >"$T/bin/mountpoint" <<'EOF'
#!/bin/bash
set -eu
pt=${@: -1}
awk '{print $5}' "$ARCH_TEST_MOUNTINFO" | grep -Fxq -- "$pt"
EOF
cat >"$T/bin/chroot" <<'EOF'
#!/bin/bash
set -eu
if [[ "$*" == *"/bin/zsh -l"* ]]; then echo 'FAIL: --mounts abriu zsh' >&2; exit 9; fi
for host in "$ARCH_ROOT"/tmp/.arch-cmd.*; do
  [ -e "$host" ] || continue
  [[ $(stat -c %a "$host") == 600 ]]
done
for arg in "$@"; do
  if [[ "$arg" == /tmp/.arch-cmd.* ]]; then
    printf '%s\n' "$arg" >"$ARCH_TEST_INNER_SEEN"
  fi
done
EOF
chmod 0755 "$T/bin"/*

export PATH="$T/bin:$PATH"
export TMPDIR="$T"
export ARCH_TEST_MOUNTINFO="$T/mountinfo"
export ARCH_TEST_MOUNT_LOG="$T/mount.log"
export ARCH_TEST_MOUNT_MODE=ok
export ARCH_TEST_INNER_SEEN="$T/inner.seen"
export ARCHCTL_ROOT="$T/root"
export ARCHCTL_HOST_ROOT="$T/host"
export ARCHCTL_MOUNTINFO="$T/mountinfo"

sh "$T/module/bin/archctl" mounts >"$T/archctl.out"
[[ -f "$T/root/run/.devsan-mounts-ok" ]]
grep -q '^version=3$' "$T/root/run/.devsan-mounts-ok"
for key in dev devpts proc sys run shm system apex linkerconfig sdcard vendor selinuxfs vendor-ddk binderfs; do
  grep -q "^$key=1$" "$T/root/run/.devsan-mounts-ok"
done
! grep -q '^tmp=' "$T/root/run/.devsan-mounts-ok"
grep -q "size=256M.*$T/root/run" "$T/mount.log"
grep -q "$T/root/dev/binderfs" "$T/mount.log"
! grep -Eq -- "(tmpfs|bind|rbind) $T/root/tmp( |$)" "$T/mount.log"
[[ ! -e "$T/root/media/sdcard" && ! -e "$T/root/sdcard" ]]

# Idempotência: a segunda execução não chama mount.
before=$(wc -l <"$T/mount.log")
sh "$T/module/bin/archctl" mounts >"$T/archctl.second.out"
after=$(wc -l <"$T/mount.log")
[[ $before == "$after" ]]

# rc=0 sem mount real não pode produzir marker nem sucesso.
rm -rf "$T/root" "$T/mountinfo" "$T/mount.log"
mkdir -p "$T/root/usr" "$T/root/etc"
: >"$T/mountinfo"
export ARCH_TEST_MOUNT_MODE=noop
if sh "$T/module/bin/archctl" mounts >"$T/archctl.noop.out" 2>&1; then
  echo "FAIL: archctl aceitou mount rc=0 sem mountpoint" >&2
  exit 1
fi
[[ ! -e "$T/root/run/.devsan-mounts-ok" ]]
grep -q '\[ FALHA \]' "$T/archctl.noop.out"

if sh "$T/module/bin/archctl" doctor >"$T/doctor.fail" 2>&1; then echo "FAIL: tee ocultou rc do doctor"; exit 1; fi
# arch-enter usa a mesma política e limpa o temporário 0600 do comando.
export ARCH_TEST_MOUNT_MODE=ok
export ARCH_ROOT="$T/root"
export ARCH_HOST_ROOT="$T/host"
export ARCH_MOUNTINFO="$T/mountinfo"
sh "$T/module/bin/arch-enter" -c 'echo teste' >"$T/arch-enter.out"
[[ -f "$ARCH_TEST_INNER_SEEN" ]]
inner=$(cat "$ARCH_TEST_INNER_SEEN")
[[ "$inner" == /tmp/.arch-cmd.* ]]
[[ -z $(find "$T/root/tmp" -name '.arch-cmd.*' -print -quit) ]]
grep -q '^vendor-ddk=1$' "$T/root/run/.devsan-mounts-ok"

sh "$T/module/bin/arch-enter" --mounts
# Teste real de chroot em rootfs isolado: o guest precisa receber /tmp/... e
# conseguir abrir o script. Copiamos zsh/env e suas libs, sem pacotes novos.
rm -f "$T/bin/chroot"
mkdir -p "$T/root/usr/bin" "$T/root/usr/lib" "$T/root/home/deivi" "$T/root/dev"
copy_dynamic() {
  local bin=$1 lib
  cp "$bin" "$T/root$bin"
  while read -r lib; do
    mkdir -p "$T/root$(dirname "$lib")"
    cp "$lib" "$T/root$lib"
  done < <(ldd "$bin" | awk '$1 ~ /^\// {print $1} /=> \// {print $3}')
}
copy_dynamic /usr/bin/zsh
copy_dynamic /usr/bin/env
[ -e "$T/root/bin" ] || ln -s usr/bin "$T/root/bin"
[ -e "$T/root/lib" ] || ln -s usr/lib "$T/root/lib"
[ -e "$T/root/dev/null" ] || mknod "$T/root/dev/null" c 1 3
chmod 666 "$T/root/dev/null"
PATH="$T/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  sh "$T/module/bin/arch-enter" -c 'printf "%s\n" "$0"; test -r "$0"' >"$T/arch-enter.real.out"
grep -Eq '^/tmp/\.arch-cmd\.[[:alnum:]]+$' "$T/arch-enter.real.out"
[[ -z $(find "$T/root/tmp" -name '.arch-cmd.*' -print -quit) ]]

echo "PASS: archctl/arch-enter — marker, idempotência, rc=0 falso, temp 0600 e chroot real"

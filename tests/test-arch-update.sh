#!/usr/bin/env bash
# Teste offline do bin/arch-update (sintaxe, ajuda e contratos com o modulo).
set -euo pipefail
cd "$(dirname "$0")/.."
sh -n module/ArchLinux/bin/arch-update
out=$(sh module/ArchLinux/bin/arch-update --help)
grep -q -- '--chroot-only' <<<"$out"
grep -q -- '--module-only' <<<"$out"
grep -q -- '--check' <<<"$out"
# precisa manter o chroot montado/reparado e atualizar o chroot pelo pacman
grep -q 'archctl" mounts\|archctl mounts' module/ArchLinux/bin/arch-update
grep -q 'archctl" repair\|archctl repair' module/ArchLinux/bin/arch-update
grep -q 'pacman -Syu' module/ArchLinux/bin/arch-update
grep -q 'ksud' module/ArchLinux/bin/arch-update
grep -q 'SHA256' module/ArchLinux/bin/arch-update
grep -q 'arch-install' module/ArchLinux/bin/arch-update
# arquivo precisa estar no customize e executavel
test -x module/ArchLinux/bin/arch-update
grep -q 'bin/arch-update' module/ArchLinux/customize.sh
echo PASS-arch-update

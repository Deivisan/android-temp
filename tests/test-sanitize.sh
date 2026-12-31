#!/bin/bash
# Teste offline do rootfs/sanitize.sh: segredos/caches/historicos fora; sistema e OpenCode-Rodin ficam.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d "${TMPDIR:-/tmp}/test-sanitize.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM
R=$T/root

mkdir -p "$R/etc/ssh" "$R/root/.ssh" "$R/home/deivi/.ssh" "$R/home/deivi/.local/bin"          "$R/home/deivi/.local/share/opencode" "$R/home/deivi/.config/opencode" "$R/home/deivi/.cache/opencode"          "$R/usr/bin" "$R/var/cache/pacman/pkg" "$R/var/log" "$R/tmp" "$R/var/tmp" "$R/run"
touch "$R/etc/ssh/ssh_host_ed25519_key" "$R/etc/ssh/ssh_host_ed25519_key.pub" "$R/etc/ssh/ssh_host_rsa_key"
echo key > "$R/root/.ssh/authorized_keys"
echo key > "$R/home/deivi/.ssh/authorized_keys"
echo host > "$R/home/deivi/.ssh/known_hosts"
echo priv > "$R/root/.ssh/id_ed25519"
mkdir -p "$R/root/.config/rodin/memory" "$R/root/.config/rodin/ssh"
echo 'meu nome: X' > "$R/root/.config/rodin/memory/USER.md"
echo 'pc|root|1.2.3.4|22||' > "$R/root/.config/rodin/ssh/contatos.tsv"
echo hist > "$R/root/.bash_history"
echo hist > "$R/home/deivi/.zsh_history"
echo cred > "$R/home/deivi/.local/share/opencode/auth.json"
echo cfg > "$R/home/deivi/.config/opencode/opencode.jsonc"
echo cache > "$R/home/deivi/.cache/opencode/x"
echo '#!/bin/sh' > "$R/home/deivi/.local/bin/OpenCode-Rodin"; chmod 755 "$R/home/deivi/.local/bin/OpenCode-Rodin"
ln -sf OpenCode-Rodin "$R/home/deivi/.local/bin/opencode"
echo pkg > "$R/var/cache/pacman/pkg/foo.pkg.tar.zst"
echo log > "$R/var/log/pacman.log"
echo tmp > "$R/tmp/lixo"; echo h > "$R/tmp/.oculto"
echo vt > "$R/var/tmp/x"; echo pid > "$R/run/sshd.pid"
echo 'root:x:0:0::/root:/bin/bash' > "$R/etc/passwd"
echo '#!/bin/sh' > "$R/usr/bin/zsh"; chmod 755 "$R/usr/bin/zsh"

if command -v python3 >/dev/null 2>&1; then python3 -c 'import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1])' "$R/etc/sock-teste" 2>/dev/null || true; fi
ARCH_ROOT=$R sh rootfs/sanitize.sh
[ ! -e "$R/etc/sock-teste" ]

# segredos fora
[ -z "$(ls "$R/etc/ssh"/ssh_host_* 2>/dev/null)" ]
[ ! -e "$R/root/.ssh/authorized_keys" ]
[ ! -e "$R/home/deivi/.ssh/authorized_keys" ]
[ ! -e "$R/home/deivi/.ssh/known_hosts" ]
[ ! -e "$R/root/.ssh/id_ed25519" ]
[ ! -e "$R/root/.config/rodin" ]
[ ! -e "$R/root/.bash_history" ]
[ ! -e "$R/home/deivi/.zsh_history" ]
[ ! -e "$R/home/deivi/.local/share/opencode" ]
[ ! -e "$R/home/deivi/.config/opencode" ]
[ ! -e "$R/home/deivi/.cache/opencode" ]
[ -z "$(ls "$R/var/cache/pacman/pkg" 2>/dev/null)" ]
[ ! -s "$R/var/log/pacman.log" ]
[ -z "$(ls "$R/tmp" 2>/dev/null)" ]
[ -z "$(ls -A "$R/var/tmp" 2>/dev/null)" ]
[ -z "$(ls "$R/run" 2>/dev/null)" ]
# essenciais ficam
[ -f "$R/etc/passwd" ]
[ -x "$R/usr/bin/zsh" ]
[ -x "$R/home/deivi/.local/bin/OpenCode-Rodin" ]
[ -L "$R/home/deivi/.local/bin/opencode" ]
# dirs .ssh continuam existindo (700)
[ -d "$R/root/.ssh" ]

echo "PASS: sanitize (segredos/caches/historicos fora; sistema + OpenCode-Rodin preservados)"

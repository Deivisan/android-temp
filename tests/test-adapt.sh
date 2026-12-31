#!/bin/bash
# Teste offline do bin/adapt: fixes de arquivos, idempotencia e opencode (curl/tar falsos).
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d "${TMPDIR:-/tmp}/test-adapt.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM
R=$T/root
mkdir -p "$R/etc/profile.d" "$R/etc/zsh" "$R/usr/share/zoneinfo/America" "$R/etc/ssh/sshd_config.d" "$R/usr/bin" "$R/root/.local/bin"
echo 'NAME="Arch Linux ARM"' > "$R/etc/os-release"
printf 'root:\$6\$hash:19000:0:99999:7:::\n' > "$R/etc/shadow"
printf 'root:x:0:0::/root:/bin/bash\n' > "$R/etc/passwd"
printf '%%wheel ALL=(ALL:ALL) ALL\n' > "$R/etc/sudoers"
cat > "$R/etc/pacman.conf" <<'X'
[options]
CheckSpace
DownloadUser = alpm
#DisableSandboxFilesystem
#DisableSandboxSyscalls
X
printf '127.0.0.1 localhost\n' > "$R/etc/hosts"
ln -sf /run/systemd/resolve/resolv.conf "$R/etc/resolv.conf"
touch "$R/usr/share/zoneinfo/America/Bahia"
printf 'case $( /usr/bin/tty ) in\n' > "$R/etc/profile.d/gpm.sh"
printf "emulate sh -c 'source /etc/profile'\n" > "$R/etc/zsh/zprofile"

ARCH_ROOT=$R sh module/ArchLinux/bin/adapt files
[ -f "$R/etc/resolv.conf" ] && [ ! -L "$R/etc/resolv.conf" ]
grep -q '^nameserver 1.1.1.1$' "$R/etc/resolv.conf"
grep -q '^nameserver 8.8.8.8$' "$R/etc/resolv.conf"
grep -q '^DisableSandboxFilesystem$' "$R/etc/pacman.conf"
grep -q '^#CheckSpace$' "$R/etc/pacman.conf"
! grep -q '^CheckSpace$' "$R/etc/pacman.conf"
grep -q localhost "$R/etc/hosts"
[ "$(cat "$R/etc/hostname")" = Rodin ]
grep -qE '^127\.0\.1\.1[[:space:]]+Rodin$' "$R/etc/hosts"
[ "$(readlink "$R/etc/localtime")" = /usr/share/zoneinfo/America/Bahia ]
grep -q '/usr/bin/tty 2>/dev/null' "$R/etc/profile.d/gpm.sh"
grep -q "source /etc/profile' 2>/dev/null" "$R/etc/zsh/zprofile"
[ -f "$R/etc/profile.d/10-local-bin.sh" ]
grep -q 'HOME/.local/bin' "$R/etc/profile.d/10-local-bin.sh"

# idempotencia
ARCH_ROOT=$R sh module/ArchLinux/bin/adapt files
[ "$(grep -c '^DisableSandboxFilesystem$' "$R/etc/pacman.conf")" = 1 ]
[ "$(grep -c nameserver "$R/etc/resolv.conf")" = 2 ]

# user: root sem senha, ~/Projetos, gitconfig
ARCH_ROOT=$R sh module/ArchLinux/bin/adapt user
awk -F: '$1=="root" && $2=="" {f=1} END{exit(f?0:1)}' "$R/etc/shadow"
[ -d "$R/root/Projetos" ]
grep -q 'defaultBranch = main' "$R/root/.gitconfig"
awk -F: '$1=="root" && $7=="/usr/bin/zsh" {f=1} END{exit(f?0:1)}' "$R/etc/passwd"
grep -qE '^root ALL=\(ALL:ALL\) NOPASSWD: ALL$' "$R/etc/sudoers"
grep -qE '^%wheel ALL=\(ALL:ALL\) NOPASSWD: ALL$' "$R/etc/sudoers"
[ "$(grep -cE '^%wheel ALL=\(ALL:ALL\) ALL$' "$R/etc/sudoers")" = 0 ]
grep -q '^@includedir /etc/sudoers.d' "$R/etc/sudoers"

# profile: zsh Rodin + prompt + opencode.jsonc
OLD="dev""san"
mkdir -p "$R/root/.config/$OLD/legacy"
printf 'legacy\n' > "$R/root/.config/$OLD/legacy/profile.zsh"
printf '# perfil legado\n[[ -f /root/.config/%s/legacy/profile.zsh ]] && source /root/.config/%s/legacy/profile.zsh\n' "$OLD" "$OLD" >> "$R/root/.zshrc"
ARCH_ROOT=$R sh module/ArchLinux/bin/adapt profile
[ -f "$R/root/.config/rodin/profile.zsh" ]
[ -f "$R/root/.config/rodin/profile-cru.zsh" ]
[ -f "$R/root/.config/rodin/profile-agentic.zsh" ]
! grep -rqi "$OLD" "$R/root/.zshrc" "$R/root/.config/rodin" 2>/dev/null
! grep -qE '^alias (node|npm|npx)=' "$R/root/.config/rodin/profile-agentic.zsh"
grep -q 'alias b=' "$R/root/.config/rodin/profile-agentic.zsh"
[ ! -e "$R/root/.config/$OLD" ]
grep -q '.config/rodin/profile.zsh' "$R/root/.zshrc"
grep -qF '# Rodin — perfil zsh (chroot)' "$R/root/.zshrc"
! grep -q 'perfil legado' "$R/root/.zshrc"
grep -qF 'PROMPT=' "$R/root/.config/rodin/profile-agentic.zsh"
grep -qF "Rodin > " "$R/root/.config/rodin/profile-agentic.zsh"
grep -qF 'PROMPT=' "$R/root/.config/rodin/profile-cru.zsh"
[ "$(cat "$R/root/.config/rodin/edition")" = agentic ]
grep -qF '"default_agent": "rodin"' "$R/root/.config/opencode/opencode.jsonc"
grep -qF '"rodin": {' "$R/root/.config/opencode/opencode.jsonc"
grep -qF 'deepseek-v4.1-flash-free' "$R/root/.config/opencode/opencode.jsonc"
grep -qF '"disabled": true' "$R/root/.config/opencode/opencode.jsonc"
! grep -qE 'sk-|AIza|vck_' "$R/root/.config/opencode/opencode.jsonc"
[ -f "$R/root/.config/opencode/RODIN.md" ]
grep -qF 'IA pessoal' "$R/root/.config/opencode/RODIN.md"
grep -qF 'rodin-boot' "$R/root/.config/opencode/RODIN.md"
grep -qi 'onboarding' "$R/root/.config/opencode/RODIN.md"
[ -x "$R/usr/local/sbin/rodin-boot" ]
[ -x "$R/usr/local/bin/rodin-agentes" ]
[ -x "$R/usr/bin/tmux" ] && [ -x "$R/usr/bin/fastfetch" ]
[ -e "$R/usr/lib/libutempter.so.0" ] && [ -e "$R/usr/lib/libyyjson.so.0" ]
[ -f "$R/root/.config/opencode/skills/rodin-sessoes/SKILL.md" ]
[ -f "$R/root/.config/opencode/skills/rodin-mcp/SKILL.md" ]
[ -f "$R/root/.config/rodin/memory/USER.md" ]
[ -f "$R/root/.config/rodin/mcp/README.md" ]
# memoria do usuario nunca e sobrescrita pelo adapt
printf 'meu nome: Teste\n' > "$R/root/.config/rodin/memory/USER.md"
# troca de edicao explicita (cru) + preserva memoria
ADAPT_EDITION=cru ARCH_ROOT=$R sh module/ArchLinux/bin/adapt profile >/dev/null
[ "$(cat "$R/root/.config/rodin/edition")" = cru ]
grep -q 'meu nome: Teste' "$R/root/.config/rodin/memory/USER.md"
# reparo sem ADAPT_EDITION preserva a edicao escolhida
ARCH_ROOT=$R sh module/ArchLinux/bin/adapt profile >/dev/null
[ "$(cat "$R/root/.config/rodin/edition")" = cru ]
# volta pro agentic para os testes seguintes
ADAPT_EDITION=agentic ARCH_ROOT=$R sh module/ArchLinux/bin/adapt profile >/dev/null
[ "$(cat "$R/root/.config/rodin/edition")" = agentic ]
# idempotente (nao duplica o source no .zshrc)
ARCH_ROOT=$R sh module/ArchLinux/bin/adapt profile
[ "$(grep -c '.config/rodin/profile.zsh' "$R/root/.zshrc")" = 1 ]

# opencode: fake curl/tar
mkdir -p "$T/bin"
cat > "$T/bin/curl" <<'X'
#!/bin/bash
out=""
while [ $# -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2;; *) shift;; esac
done
printf 'tarball' > "$out"
printf 'curl %s\n' "$*" >> "${FAKE_CURL_LOG:-/dev/null}"
X
cat > "$T/bin/tar" <<'X'
#!/bin/bash
C=.; F=
while [ $# -gt 0 ]; do
  case "$1" in -C) C=$2; shift 2;; -f) F=$2; shift 2;; -* ) shift;; *) shift;; esac
done
mkdir -p "$C/opencode-rodin-v2.5.1-rodin.4-linux-arm64"
printf '#!/bin/sh\necho fake\n' > "$C/opencode-rodin-v2.5.1-rodin.4-linux-arm64/OpenCode-Rodin"
X
chmod 755 "$T/bin/curl" "$T/bin/tar"
export PATH="$T/bin:$PATH"
export FAKE_CURL_LOG=$T/curl.log
SHA=$(printf 'tarball' | sha256sum | awk '{print $1}')
cat > "$T/config.env" <<X
OPENCODE_URL=https://example.invalid/opencode-rodin-v2.5.1-rodin.4-linux-arm64.tar.gz
OPENCODE_SHA256=$SHA
X

ARCH_ROOT=$R ADAPT_CONFIG=$T/config.env sh module/ArchLinux/bin/adapt opencode
[ -x "$R/root/.local/bin/OpenCode-Rodin" ]
[ -L "$R/root/.local/bin/opencode" ]
[ "$(readlink "$R/root/.local/bin/opencode")" = OpenCode-Rodin ]
# idempotente: nao baixa de novo
before=$(wc -l < "$FAKE_CURL_LOG")
ARCH_ROOT=$R ADAPT_CONFIG=$T/config.env sh module/ArchLinux/bin/adapt opencode
after=$(wc -l < "$FAKE_CURL_LOG")
[ "$before" = "$after" ]

# sha errado -> falha
rm -f "$R/root/.local/bin/OpenCode-Rodin"
cat > "$T/config-bad.env" <<X
OPENCODE_URL=https://example.invalid/opencode-rodin-v2.5.1-rodin.4-linux-arm64.tar.gz
OPENCODE_SHA256=0000000000000000000000000000000000000000000000000000000000000000
X
if ARCH_ROOT=$R ADAPT_CONFIG=$T/config-bad.env sh module/ArchLinux/bin/adapt opencode >/dev/null 2>&1; then
  echo "FAIL: adapt aceitou sha errado" >&2; exit 1
fi
[ ! -e "$R/root/.local/bin/OpenCode-Rodin" ]

echo "PASS: adapt files/opencode (fixes, idempotencia, sha)"

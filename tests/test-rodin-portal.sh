#!/bin/bash
# Teste offline do perfil Agentic/Cru, SSH contatos/chaves, rodin-boot/agentes e configs.
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d "${TMPDIR:-/tmp}/test-rodin-portal.XXXXXX")
trap 'rm -rf -- "$T"' EXIT INT TERM

# sintaxe
zsh -n module/ArchLinux/share/rodin/profile.zsh
zsh -n module/ArchLinux/share/rodin/profile-cru.zsh
zsh -n module/ArchLinux/share/rodin/profile-agentic.zsh
zsh -n module/ArchLinux/share/rodin/sbin/rodin-boot
sh -n module/ArchLinux/share/rodin/bin/rodin-agentes
for f in module/ArchLinux/bin/* module/ArchLinux/service.sh module/ArchLinux/post-fs-data.sh module/ArchLinux/customize.sh module/ArchLinux/action.sh module/ArchLinux/uninstall.sh; do
  sh -n "$f"
done

# sem referencias antigas (devsan/kazuma) no perfil/skills/share
if grep -rniE 'devsan|kazuma' module/ArchLinux/share/rodin module/ArchLinux/bin/arch-enter module/ArchLinux/bin/archctl module/ArchLinux/bin/adapt 2>/dev/null; then
  echo 'FAIL: referencia antiga no perfil/modulo'; exit 1
fi

# opencode.jsonc valido (JSONC) + YOLO + MCPs desligados
python3 - <<'PY'
import json, re, sys
from pathlib import Path
raw = Path("module/ArchLinux/share/rodin/opencode.jsonc").read_text()
clean = "\n".join(l for l in raw.splitlines() if not l.lstrip().startswith("//"))
cfg = json.loads(clean)
assert cfg["default_agent"] == "rodin"
assert any(p.get("action") == "*" and p.get("effect") == "allow" for p in cfg["permissions"])
servers = cfg["mcp"]["servers"]
for name in ("telegram", "android", "monitor"):
    assert name in servers and servers[name].get("disabled") is True, name
assert "deepseek-v4.1-flash-free" in cfg["model"]
print("PASS: opencode.jsonc")
PY

# skills catalogadas
n=0
for d in module/ArchLinux/share/rodin/skills/*/; do
  n=$((n+1))
  [ -f "$d/SKILL.md" ]
  grep -q '^name:' "$d/SKILL.md"
  grep -q '^description:' "$d/SKILL.md"
done
[ "$n" -ge 8 ]

# memoria + mcp prontos
for f in MEMORY.md USER.md DEVICE.md PROJETOS.md APRENDIZADOS.md; do [ -f "module/ArchLinux/share/rodin/memory/$f" ]; done
[ -f module/ArchLinux/share/rodin/mcp/README.md ]

# rodin-boot help (nao escreve nada) e rodin-agentes list
zsh module/ArchLinux/share/rodin/sbin/rodin-boot help | grep -q 'rodin-boot'
sh module/ArchLinux/share/rodin/bin/rodin-agentes list | grep -q 'claude'
sh module/ArchLinux/share/rodin/bin/rodin-agentes list | grep -q 'opencode'

# perfil agentic: funcoes, contatos SSH e chaves (HOME temporario)
H=$T/home; mkdir -p "$H"
HOME=$H zsh -f -i -c '
  source module/ArchLinux/share/rodin/profile-agentic.zsh
  for f in status rodin-fetch projetos ssh ssh-contato ssh-chaves ssh-chave orfas matar-orfas sessoes agentes ajuda; do
    whence -w "$f" >/dev/null || { print -u2 "falta funcao $f"; exit 1; }
  done
  ssh-contato add pc root@192.168.0.10 -p 2222 -n "laboratorio" >/dev/null
  grep -q "^pc|root|192.168.0.10|2222|" "$HOME/.config/rodin/ssh/contatos.tsv"
  grep -q "Host pc" "$HOME/.ssh/config.d/rodin-contatos"
  grep -q "Port 2222" "$HOME/.ssh/config.d/rodin-contatos"
  grep -q "Include config.d/rodin-contatos" "$HOME/.ssh/config"
  ssh-contato renomear pc pc-lab >/dev/null
  grep -q "Host pc-lab" "$HOME/.ssh/config.d/rodin-contatos"
  ! grep -q "Host pc$" "$HOME/.ssh/config.d/rodin-contatos"
  ssh-chave nova lab >/dev/null 2>&1
  [ -f "$HOME/.ssh/lab" ] && [ -f "$HOME/.ssh/lab.pub" ]
  grep -q "^lab|" "$HOME/.config/rodin/ssh/chaves.tsv"
  ssh-contato rm pc-lab >/dev/null
  ! grep -q "^pc-lab|" "$HOME/.config/rodin/ssh/contatos.tsv"
' </dev/null

# dispatcher: cru x agentic
D=$T/disp; mkdir -p "$D/.config/rodin"
cp module/ArchLinux/share/rodin/profile*.zsh "$D/.config/rodin/"
printf 'cru\n' > "$D/.config/rodin/edition"
out=$(HOME=$D zsh -f -i -c 'source "$HOME/.config/rodin/profile.zsh"; print -r -- "$PROMPT"' </dev/null | tail -1)
case "$out" in *root@Rodin*) ;; *) echo "FAIL: prompt cru: $out"; exit 1 ;; esac
printf 'agentic\n' > "$D/.config/rodin/edition"
out=$(HOME=$D zsh -f -i -c 'source "$HOME/.config/rodin/profile.zsh"; whence -w ssh-contato' </dev/null | tail -1)
case "$out" in *function*) ;; *) echo "FAIL: dispatcher agentic"; exit 1 ;; esac

# autoboot/edition/orphans existem no archctl e service.sh
grep -q 'do_autoboot' module/ArchLinux/bin/archctl
grep -q 'do_orphans' module/ArchLinux/bin/archctl
grep -q 'do_edition' module/ArchLinux/bin/archctl
grep -q 'do_boot' module/ArchLinux/bin/archctl
grep -q 'autoboot' module/ArchLinux/service.sh
grep -q 'AUTOBOOT=1' module/ArchLinux/config.env
grep -q 'new-session -A' module/ArchLinux/bin/arch-enter

echo "PASS: rodin portal (perfil, SSH, skills, boot, autoboot, edições)"
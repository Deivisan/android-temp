---
name: Rodin · Agentes de IA
description: Instalar CLIs oficiais de agentes (OpenCode, Claude Code, Codex CLI, Gemini CLI, Crush, Aider) com rodin-agentes/agentes, escolher runtime e configurar harnesses/provedores. Use quando o usuário pedir para instalar/usar outro agente de IA ou configurar provedor/modelo.
---

# Rodin · Agentes de IA

- `agentes` (menu) ou `agentes list` / `agentes instalar <nome>` (script `/usr/local/bin/rodin-agentes`).
- Nomes: `opencode` (já incluso, Rust LTS em `~/.local/bin/opencode`), `claude` (instalador oficial), `codex`, `gemini`, `crush` (via bun add -g), `aider` (pipx/pip).
- Bun-first: se faltar `bun`, o instalador tenta `pacman -S bun` (root) ou o instalador oficial; binários em `~/.bun/bin` (já no PATH).
- Nenhuma chave é criada/guardada pelo Rodin: depois de instalar, rode o CLI e configure autenticação/provedor (`/connect` no OpenCode, login do Claude/Codex/Gemini, etc.).
- Cada harness lê suas configs no próprio diretório (ex.: `~/.config/opencode/opencode.jsonc`, `~/.claude/`, `~/.codex/`). Prefira Bun; nunca instale dependências npm/node fora do necessário.
- Antes de instalar algo grande, confira espaço (`df -h /`) e rede; mostre o resultado real dos comandos.

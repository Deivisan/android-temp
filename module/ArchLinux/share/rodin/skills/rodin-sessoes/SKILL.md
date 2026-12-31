---
name: Rodin · Sessões (portal)
description: Sessões tmux persistentes do chroot, reattach pelo app portal, autoboot, matar sessões órfãs (PTY morto) e gerenciar abas/painéis. Use ao falar de sessão, terminal, app ArchLinux fechando/derrubando processos, reattach, tmux ou processos órfãos.
---

# Rodin · Sessões (portal)

O app ArchLinux é só um **portal**: cada aba/painel abre um cliente tmux (`arch-enter -s rodin`, `rodin-2`, …). O servidor tmux roda como root no chroot, iniciado no boot pelo módulo (`archctl boot`), separado do app. Force Stop do app só desconecta o cliente; os processos continuam nas sessões.

## Comandos
- `sessoes` / `tmux ls` — lista sessões persistentes.
- `tmux attach -t <nome>` — entra; sair sem matar: `Ctrl-b d` (detach).
- `tmux new-session -s <nome>` — nova sessão persistente.
- `tmux kill-session -t <nome>` — encerra uma sessão específica.
- `orfas` — lista processos do chroot cujos FDs apontam para `/dev/pts/N (deleted)` (PTY morto, não estão no tmux).
- `matar-orfas` — encerra esses órfãos (TERM e depois KILL).
- Lado Android (console/WebUI): `archctl sessions`, `archctl orphans [--kill]`, `archctl autoboot on|off|status`, `archctl boot`.

## Diagnóstico
- App reabriu e não voltou na sessão? Confira `tmux ls` e `servicos`; se o tmux não estiver de pé, rode `rodin-boot` (ou `archctl boot` no lado Android).
- Processo sobreviveu fora do tmux (versão antiga): `matar-orfas` resolve; depois reabra no portal.
- Não rode `pkill zsh`/`killall`— derruba sessões persistentes legítimas.

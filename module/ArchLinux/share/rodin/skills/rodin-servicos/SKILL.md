---
name: Rodin · Boot e serviços
description: Boot do Arch no Android via KernelSU, rodin-boot (zsh), hooks em /etc/rodin/boot.d, autoboot, archctl no lado Android e logs. Use ao mexer em inicialização, sshd, hooks, autoboot ou quando o chroot não sobe.
---

# Rodin · Boot e serviços

- O módulo KernelSU (`/data/adb/modules/ArchLinux`) monta o chroot no boot (`archctl repair`) e, com `AUTOBOOT` ligado, roda `archctl boot`: sobe sshd (porta 2222), executa `/usr/local/sbin/rodin-boot` (edição, sessões tmux, hooks `/etc/rodin/boot.d/*.sh`) e registra em `/data/adb/modules/ArchLinux/log/boot.log`.
- `AUTOBOOT` padrão é `1`; ligar/desligar: `archctl autoboot on|off|status` (WebUI tem o mesmo switch). Desligado = nada inicia no boot (sshd/tmux/hooks); abrir o app ainda cria a sessão sob demanda.
- Dentro do chroot: `rodin-boot` (boot), `rodin-boot status`, `rodin-boot restart`, `rodin-boot sessions`, `rodin-boot hooks`; atalho `servicos`.
- Hooks: scripts `*.sh` em `/etc/rodin/boot.d/` executados em ordem alfabética com `RODIN_BOOT=1`; saída vai para `/var/log/rodin-boot.log`. Para adicionar um serviço, crie um `.sh` idempotente.
- Diagnóstico: `archctl doctor`, `archctl repair`, `archctl boot`, `archctl logs 40`, `archctl status --json` (lado Android). Não reaplique sepolicy em runtime (bug SUSFS v2.4.0).

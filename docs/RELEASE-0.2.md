# ArchLinux 0.2

Arch Linux ARM em chroot no Android com root — módulo KernelSU + app portal.

## O que há de novo

- **App portal:** as sessões rodam em `tmux` no chroot e sobrevivem ao Force Stop; ao abrir, o app reanexa.
- **Autoboot:** o KernelSU inicia o Arch no boot (sshd + sessão + hooks), com opção de ligar/desligar na WebUI.
- **Duas edições:** **Cru** (Arch puro, root) e **Agentic** (zsh completo, OpenCode YOLO, skills, memória/onboarding e instalador de agentes de IA).
- **Mais controle:** `status`, `fetch` (fastfetch), SSH com contatos/chaves, limpeza de órfãos no app e no shell.
- **Base corrigida:** rootfs 20261230, fixes #5–#13, MCPs prontos e desligados sem chaves.

## Download

- **Lite** — `ArchLinux-Lite-v0.2.zip` (~1,7 MB): baixa rootfs, app 0.2 e Termux do release.
- **Full** — `ArchLinux-Full-v0.2.zip` (~973 MB): tudo incluído, instala offline.
- **App** — `ArchLinux-app-v0.2.apk` (versionCode 2).
- Hashes em `ArchLinux-v0.2-SHA256SUMS`.

## Instalação

KernelSU → Módulos → instalar o zip → reiniciar → WebUI → **Instalar Arch**.

> Issue #14 corrigida no código; validação física no rodin pendente. Testes offline verdes.
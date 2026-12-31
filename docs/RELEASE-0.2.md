# ArchLinux 0.2

Arch Linux ARM em chroot no Android com root — módulo KernelSU + app portal.

> Changelog no Telegram: https://telegra.ph/ArchLinux-02--changelog-12-31

## Novidades

- **App portal:** sessões vivem em `tmux` no chroot e sobrevivem ao Force Stop; ao abrir, o app reanexa.
- **Autoboot:** KernelSU inicia o Arch no boot (sshd + sessão + hooks), com liga/desliga na WebUI.
- **Duas edições:** **Cru** (Arch puro, root) e **Agentic** (zsh completo, OpenCode YOLO, skills, memória/onboarding e instalador de agentes de IA).
- **Mais controle:** `status`, `fetch` (fastfetch), SSH com contatos/chaves, limpeza de órfãos no app e no shell.
- **MCPs prontos e desligados** no `opencode.jsonc` (`telegram`, `android`, `monitor`), sem chaves.

## Correções e créditos

Obrigado a **@kazumacdc** (#1–#13) e **@xKIROxKUNx** (#14) pelos relatos.

- **#14 — @xKIROxKUNx:** sessões desacopladas do PTY do app via `tmux` + autoboot (`archctl boot` / `rodin-boot`); Force Stop só faz detach e reabrir reanexa. Órfãos de PTY morto: `archctl orphans --kill`, `orfas`/`matar-orfas` e botão nos Ajustes do app.
- **#5–#13 — @kazumacdc:** #5 limpeza dos APKs temporários/app; #6 etapa "terminal" (98%) na WebUI; #7 erro antigo não prende mais o cartão (Reparar limpa); #8 WebUI lê `mounts_ok`/`mounts_total` do `archctl status --json`; #9 `arch-update` usa busybox wget sem curl (ColorOS); #10 resquícios da v1.4.1/URL do `update.json`; #11 guarda da Full offline; #12 `pc/install.sh` confere SHA256 dos APKs; #13 `check-full` valida SHA256 do APK e não depende de `unzip -Z1`.
- **#1–#4 — @kazumacdc:** `--local` preserva `.gz` e dispensa curl; Termux mantém MLS/symlinks no `chcon`; `module.prop` na raiz do zip; `pc/verify.sh` checa o chroot.

## Download

- **Lite** — `ArchLinux-Lite-v0.2.zip` (~1,7 MB): baixa rootfs, app 0.2 e Termux do release.
- **Full** — `ArchLinux-Full-v0.2.zip` (~973 MB): tudo incluído, instala offline.
- **App** — `ArchLinux-app-v0.2.apk` (versionCode 2).
- Hashes em `ArchLinux-v0.2-SHA256SUMS`.

## Instalação

KernelSU → Módulos → instalar o zip → reiniciar → WebUI → **Instalar Arch**.

> Issue #14 corrigida no código; validação física no rodin pendente. Testes offline verdes.
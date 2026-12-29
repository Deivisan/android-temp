# Evidências — 29/12/2026 (rodin, Android 17, KernelSU Next 3.4.2-414-g020e3080)

## Validado no aparelho do Deivi

- **Ciclo A (PC Linux, release)** — `install.sh` do `pc-installer-v1.4.0.zip`:
  `arch-install.status` `stage=done rc=0`; `archctl doctor` → `ok=26 falhas=0`
  (depois `ok=31 falhas=0`); 18/18 mounts; sshd porta 2222; aceite uid 0 / hostname
  KAZUMA / `/tmp` no disco / `opencode` / `cmd package` pelo env Android; SSH
  `root@IP` com zsh.
- **Módulo v1.4.0 atualizado** em `/data/adb/modules/ArchLinux` (push direto das
  correções): sem reaplicar sepolicy em runtime; `ksud` descoberto em
  `/data/adb/ksud` e `/data/adb/ksu/bin/ksud`; wrapper Termux com
  `/system/bin/su` absoluto.
- **Termux**:
  - bootstrap error 403 (files criado como root) → corrigido com
    `chown -R uid:gid /data/data/com.termux/files` no `arch-install termux`;
  - abrir o Termux com grant do popup → `zsh -l` root rodando com
    `/proc/<pid>/root -> /data/arch`, hostname KAZUMA, `OpenCode-Rodin` presente.
- **Correções de código aplicadas e testadas offline** (todos os testes PASS):
  - `fix(policy)` nunca reaplicar sepolicy em runtime (bug SUSFS v2.4.0 /
    KernelSU-Next #1735 / MR 28); `ksud` em KSU Next + BakaSU.
  - `fix(termux)` chown -R de `files` inteiro; wrapper `/system/bin/su` absoluto;
    universal para bootstrap existente (remove symlink do `chsh` antes de escrever,
    backup `~/.termux/shell.bak`, `touch` em `.hushlogin`, `chmod 2755` por último).
  - `fix(install)` `--force` extrai via `chroot $R /usr/bin/tar` (symlinks absolutos
    do rootfs, ex. licenses do vim) — corrige `tar: ... not under '/data/arch'`.
  - `fix(arch-enter)` `_uz` sem `exec` (comando temporário `.arch-cmd.*` não ficava
    mais largado no `/tmp` do chroot ao usar `arch-enter -c`).
- **Ciclo B (motor como a WebUI chama, `install --source release --force`)**:
  primeira execução falhou em `extract` pelo bug do tar descrito acima (chroot
  reextraído parcialmente; status `stage=error rc=1`); correção aplicada e reexecução
  iniciada em 29/12 18:47 (resultado não coletado: USB/adb caiu — pendente conferir
  `status` quando o aparelho reconectar).

## Preparado para o agente de IA (primeiro tester externo: Kazuma, ColorOS 17)

- `AGENTS.md` (raiz): playbook completo — regras de ouro (não formatar/não apagar,
  nunca `ksud profile set` JSON, nunca sepolicy runtime, reboot só com OK), pré-requisitos,
  caminho curto, passo a passo manual, critérios de aceite, tabela de erros medidos e
  diagnóstico.
- `pc/preflight.sh`: diagnóstico **somente leitura** (aparelho/Android/kernel,
  root/ksud/gerenciador, SELinux, espaço, ferramentas, Termux/bootstrap/dono/symlink,
  estado do Arch/módulo). Exit 0 OK / 1 BLOQUEADO. Teste offline PASS.
- `pc/install.sh`: `--module-zip ZIP` (sideload via `ksud module install` com fallback
  de caminho `/data/adb/ksud` → `/data/adb/ksu/bin/ksud`), download automático dos APKs
  que faltarem (URLs do `config.env`), abertura do Termux para bootstrap quando
  necessário, mantém `--module-from` quando não há zip.
- `pc/verify.sh`: critérios de aceite (su, doctor falhas=0/tudo certo, arch-enter id/
  hostname, status done/rc=0, zsh + OpenCode-Rodin, wrapper 2755 + hushlogin, sshd,
  getenforce). Teste offline PASS.
- Testes offline: config, adapt, arch-install, pc-install, pc-preflight, pc-verify,
  pc-windows (NOT_TESTED pwsh), sanitize, webui, archlinux-mounts (sudo) — **todos PASS**.
- Auto-update do módulo: `module.prop` ganhou `updateJson` → `update.json` no `main`
  (version/versionCode/zipUrl/changelog/sha256, gerado pelo `scripts/build-release.sh`);
  KernelSU Next lê `version`, `versionCode`, `zipUrl`, `changelog` (confirmado no código do
  manager) e oferece atualizar quando `versionCode` for maior.
- Release v1.4.0 re-publicada com os zips atualizados (módulo 128022 B; pc-installer
  78542444 B).

## Pendente

- Ciclo B: conferir `arch-install.status` do `--force` reexecutado (deve estar
  `stage=done rc=0`; `nota-teste` preservado em `/data/arch/root`).
- Ciclo C (`install.sh --official`, fallback tarball oficial ~1,3 GB) — não executado.
- Ciclo D (reboot para validar post-fs-data/service/sshd) — precisa de OK do Deivi.
- Ciclo E (`uninstall.sh` sem purge + reinstalar módulo) — não executado.
- `pc/preflight.sh` contra aparelho real: ainda não rodado (adb caiu; testado só offline).
- Reboot/WebUI no aparelho do Kazuma (ColorOS 17) — a confirmar pelo tester.


## Incidente 19:43-19:53 (causa raiz: extracao --force sobre bind mounts do chroot)

- O `install --source local --force` (Ciclo B, 19:43) extraiu o rootfs via `chroot $R tar`
  **com os binds do chroot ativos**: `$R/mnt/data-android` -> `/data`, `$R/apex` -> `/apex`,
  `$R/linkerconfig` -> `/linkerconfig`, `$R/mnt/sdcard` -> `/storage/emulated/0`.
  O tarball tem as entradas de diretorio desses mountpoints como `drwx------ 0/0`; o tar
  aplicou `chmod 700 root:root` **no host** (/data ctime 19:43:11; /apex, /linkerconfig
  ctime 19:43:34).
- Consequencia: apps/servicos sem traverse em `/data` e `/apex` -> `EACCES` (webview_zygote,
  app zygotes, gms), `system_server` morreu 19:46:41 (`FATAL EXCEPTION IN SYSTEM PROCESS:
  NetworkStats` NPE ao ler /data/system/netstats) e o Android ficou em loop de zygote (o
  "desligou" visto pelo Deivi). Nada foi causado pelo kernel/reboot nosso: ctime prova o
  horario do tar.
- **Correcao no repo** (commit `e7b1698`): `arch-install` agora chama
  `unmount_chroot_mounts` (umount -l de tudo sob `$R`, mais profundo primeiro) antes de
  qualquer extracao; teste c2 cobre a ordem e que $R em si nao e desmontado.
- **Recuperacao**: reboot as 19:53 restaurou /data (771 system:system), /apex (755),
  /linkerconfig (755), /storage/emulated/0 (2770); init reaplicou perms. Modulo subiu:
  boot.log 18/18 montagens, sshd pid 5277 na 2222, `archctl doctor` ok=31 falhas=0,
  system_server/zygote/ssh/arch-enter KAZUMA ok.
- `ksud module install` do zip corrigido (module.prop na raiz) validado de novo: "Module
  installed successfully!" (fica em `/data/adb/modules_update/ArchLinux`, aplica no boot;
  o anterior falhou porque /data estava 700 root no momento).

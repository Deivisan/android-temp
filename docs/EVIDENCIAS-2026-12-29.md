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


## Reboot/panic: investigacao e saneamento (20:13-20:41)

- **AEE `pureason=kernel_panic / poffreason=AP_WDT` e `ro.boot.bootreason=kernel_panic` aparecem em
  QUALQUER reboot por software neste rodin/Infinity-X** (testado com `adb reboot` e
  `svc power reboot`): o boot volta em ~25 s, sem entrada nova no ramoops (pstore
  `console-ramoops` e md5 identico desde o comeco, kernel `6.6.143` de 08/12 — dump velho do
  slot/kernel antigo, nao do 6.6.166 atual). Ligar no botao (`reboot_longkey`) da reason limpa.
  Nao e hang do nosso modulo; o `AP_WDT` e o rotulo do AEE para reset de AP.
- **Bug real encontrado e corrigido (propagacao de mount):** toybox `mount` NAO suporta
  `--make-rprivate` (ignora/erro); os `rbind` do chroot (`/dev`, `/dev/pts`, `/sys/fs/selinux`,
  `/apex`, ...) ficavam em peer group `shared:` com o host. Desmontar um clone do chroot
  propagava e desmontava `/dev/pts` e `/sys/fs/selinux` do Android (adbd sem pty, SELinux
  Disabled). **Fix:** `make_chroot_private()` usa `chroot $R /usr/bin/mount --make-rprivate`
  (util-linux do Arch, mesmo namespace) em cada ponto do chroot; validado
  `shared_chroot=0`, `umount -l` de todos os clones nao afeta mais o host.
- **Bug real 2 (perms via ksud):** o instalador do KernelSU extrai `bin/*` e `*.sh` como 644
  (`arch-enter: Permission denied` depois de aplicar `modules_update`). **Fix:** `customize.sh`
  no zip (chmod 755) + guarda no `post-fs-data.sh`; validado no `modules_update` (755).
- **Estrategia SELinux:** removido o `ksud sepolicy apply` manual do `post-fs-data.sh` — o
  KernelSU/BakaSU carrega `sepolicy.rule` nativamente some no boot (docs oficiais do modulo).
  Validado apos reboot com `getenforce=Enforcing`: Termux abriu, `zsh` root com
  `/proc/<pid>/root -> /data/arch`. `selinux_hide` esta DISABLED (bugs KSU-Next #1735,
  KSU #4093, BakaSU #634 / susfs4ksu MR 28; o fonte local do kernel 6.6.166 ja tem
  `type_value` = fix MR 28).
- **Boot final validado 4x** (20:38 longkey, `adb reboot` 20:39, `svc power reboot` 20:40):
  `boot.log` 17/17 mounts, `archctl doctor` ok=30 falhas=0, sshd 2222, host
  `/dev/pts`+`selinuxfs` montados, `modules_update` aplicado, Termux->Arch ok.

## Auditoria posterior — 20:45–20:47

- Correção da conclusão anterior: nos dois reboots comandados o AEE indicou AP_WDT e o pstore permaneceu idêntico. Isso não determina a causa dos cortes espontâneos nem exclui panic sem registro. Não houve novo reboot induzido nesta auditoria.
- Antes dos patches: 22 arquivos conferidos no módulo ativo; README.md e customize.sh ausentes no live, sem atualização pendente. ZIP público com module.prop na raiz (#3).
- verify real após #4: OpenCode, zsh, doctor, shell e sshd OK. Saída 1: último estado do motor idle/desinstalado após uninstall sem purge, não há comprovação de nova instalação completa. Não reescrever o status para obter PASS.
- #2: categorias MLS ausentes no login do Termux. Restauradas no rodin a partir do diretório do app; login e wrapper conferidos, modo 2755 no wrapper e Enforcing. Falta testar nova sessão no ColorOS.
- #1: extensão gzip preservada no PC e no download; curl ausente ainda pendente. Ciclo oficial só simulado: URL HTTP sem hash fixo não foi executada. Não usar --force como prova de instalação limpa.
- Suíte offline passou (PowerShell apenas estático). WebUI visual e reinícios espontâneos continuam em aberto.
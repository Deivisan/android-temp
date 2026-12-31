# AGENTS.md — instalar/consertar o Rodin Linux (Arch Linux ARM em chroot) por agente de IA

Este repositório é auto-suficiente para um agente de IA (OpenCode, Claude Code, Codex…)
instalar **do zero** o chroot Arch Linux ARM em um aparelho Android arm64 (testado no
**POCO X7 Pro / `rodin`**) com o PC conectado por USB (`adb`), partindo de um aparelho
com **root (KernelSU Next/BakaSU)**. O Termux é opcional — o fluxo padrão usa a WebUI.
Tudo que foi medido está aqui: comandos, critérios de aceite e a tabela de erros com a
correção.

## Regras de ouro (não violar)

- **PT-BR**. Nunca invente sucesso: rode o comando e cole a saída real.
- **Nada toca** `/system`, `/vendor`, `/boot`, partição, slot, recovery, bootloader ou
  `fastboot`. Só `/data/arch`, `/data/adb/modules/ArchLinux`, `/data/local/tmp` e o
  wrapper do Termux em `/data/data/com.termux/files/home/.termux/shell`.
- **Nunca** `adb uninstall`/`pm uninstall` app do usuário (Termux de outro canal fica).
- **Nunca** `ksud profile set …` com JSON para conceder root (derrubou o system_server em
  29/12/2026). Root do Termux só pelo **popup Permitir** do gerenciador KernelSU.
- **Nunca formate/apague o aparelho do dono**: proibido `uninstall --purge`,
  `rm -rf /data/arch`, `rm -rf /data/data/com.termux`, factory reset, flash, fastboot,
  `pm uninstall`. O caminho normal **não apaga nada**: só cria `/data/arch` (~2 GB), o
  módulo em `/data/adb/modules/ArchLinux` e troca o login shell do Termux (com backup em
  `~/.termux/shell.bak` se já existia um shell custom). Reboot só com OK explícito do dono.
- **Este pacote será testado primeiro no aparelho do Rodin (ColorOS 17)**: se
  `getprop ro.build.version.release` não for 17 ou o device não for `rodin`, relate os
  avisos do preflight e siga só com o que é reversível (nada de purge/reboot).
- **Nunca** `ksud sepolicy apply` em runtime: com SUSFS v2.4.0 (KernelSU-Next #1735 /
  susfs4ksu MR 28) isso colide buckets e quebra `selinux_android_setcontext` de todos os
  apps. O sepolicy do módulo só roda no `post-fs-data` do boot.
- Comandos de teste/execução com `sudo`/build no PC: `/tmp` é tmpfs com quota; use
  `TMPDIR=$HOME/.cache/tmp/opencode`.

## Estado esperado do aparelho (pré-requisitos)

| Item | Como conferir | Se faltar |
|---|---|---|
| `adb` enxerga o rodin | `adb devices` → `5T5LX8MJAMKZMZE6 device` | cabo/USB depuração; aceitar "Permitir depuração USB" |
| root ativo (`su`) | `adb shell 'su -c id'` → `uid=0` | abrir o gerenciador KernelSU/ksud, autorizar o popup; se o gerenciador estiver com erro de versão/UAPI, instale o APK do **mesmo commit do kernel** (ex.: `KernelSU_Next_v3.4.2-414-g020e3080_…-release.apk`), nunca o release v3.4.2 oficial |
| `ksud` presente | `su -c 'ls /data/adb/ksud /data/adb/ksu/bin/ksud'` | o `su` do kernel depende dele; reinstale o gerenciador/versão certa |
| Termux instalado | `su -c 'ls /data/data/com.termux/files/usr/bin/login'` | o `install.sh` instala o APK da release e abre o app uma vez; ou instale o APK manualmente |
| ≥ 5 GB livres em `/data` | `adb shell 'df -k /data'` | liberar espaço |

O `install.sh` já cuida sozinho de tudo abaixo. O passo a passo manual fica para quando
alguma etapa falhar ou se quiser reproduzir à mão.

## Caminho curto (recomendado para agente)

> **Antes de instalar qualquer coisa, rode `bash pc/preflight.sh` e leia o relatório.**
> Ele é **somente leitura**: não escreve, não instala, não reinicia, não apaga nada.
> Se der `BLOQUEADO` (falhas), pare e reporte ao dono do aparelho. Avisos (ex.: Android
> diferente de 17, aparelho não-rodin, Termux sem bootstrap) não bloqueiam, mas devem ser
> citados no relatório final.

```sh
# 0) diagnostico somente leitura (sempre primeiro)
bash pc/preflight.sh --serial 5T5LX8MJAMKZMZE6

# 1) confere aparelho + root
adb devices
adb shell 'su -c id'                       # precisa conter uid=0

# 2) baixa o zip do módulo do release (a menos que já exista em out/)
mkdir -p out
curl -fsSL -o out/ArchLinux-Lite-v0.1.zip \
  https://github.com/Deivisan/android-temp/releases/download/v0.1/ArchLinux-Lite-v0.1.zip

# 3) instala TUDO pelo PC (Linux; no Windows use install.bat/install.ps1)
#    instala/atualiza APKs se faltarem (baixa do release), instala o módulo via
#    ksud module install (ou copia module/ArchLinux), extrai o rootfs, adapta, sobe sshd,
#    aplica o wrapper do Termux e instala a chave SSH do PC
bash pc/install.sh --serial 5T5LX8MJAMKZMZE6 --module-zip out/ArchLinux-Lite-v0.1.zip

# 4) verifica critérios de aceite (exit 0 = tudo verde)
bash pc/verify.sh --serial 5T5LX8MJAMKZMZE6
```

Se `out/ArchLinux-Lite-v0.1.zip` não existir e o `--module-zip` for omitido, o
`install.sh` copia `module/ArchLinux` direto (via `arch-install --module-from`), que
também deixa o módulo ativo sem reboot. Os APKs ausentes são baixados do release
automaticamente (URLs em `module/ArchLinux/config.env`).

**Importante sobre o zip do módulo:** ele tem `module.prop` **na raiz do zip** (formato
KernelSU/Magisk; o `scripts/build-release.sh` valida isso). O `ksud module install ZIP`
instala em `/data/adb/modules_update/ArchLinux` e **só entra em vigor no próximo boot**
(sem hot install, porque hot install do ksud reaplica `sepolicy.rule` em runtime — risco com
SUSFS antigo, #1735); por isso o `pc/install.sh --module-zip` copia `module/ArchLinux`
para a pasta ativa e instala tudo na hora, sem reboot.

Flags úteis: `--official` (exige URL HTTPS e hash confiável configurados),
`--local ARQ.tar.gz` (offline), `--no-termux`, `--no-module`, `--module-zip ARQ.zip`.

O `install.sh` termina imprimindo `ssh -p 2222 -i ~/.ssh/rodin_arch root@<IP>`.

## Passo a passo manual (equivalente, tudo por adb)

```sh
S=5T5LX8MJAMKZMZE6
# 0) módulo KernelSU (sideload do zip; também pode ser feito em KernelSU → Módulos → Instalar de um arquivo)
adb -s $S push out/ArchLinux-Lite-v0.1.zip /data/local/tmp/
adb -s $S shell "su -c 'K=/data/adb/ksud; [ -x \$K ] || K=/data/adb/ksu/bin/ksud; \$K module install /data/local/tmp/ArchLinux-Lite-v0.1.zip'"
adb -s $S shell 'su -c "ls -l /data/adb/modules/ArchLinux/bin/arch-install"'

# 1) rootfs + adapt + sshd (baixa 955 MB do release NO APARELHO e confere sha256)
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/arch-install install --source release"'
#    (já instalado e quer reextrair por cima sem apagar dados: --force)
#    (fallback sem o nosso rootfs: --source official)

# 2) wrapper do Termux (funciona com bootstrap novo OU já existente)
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/arch-install termux"'

# 3) chave SSH do PC
ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/rodin_arch -C rodin-arch   # se não existir
adb -s $S push ~/.ssh/rodin_arch.pub /data/local/tmp/rodin_arch.pub
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/arch-install key add /data/local/tmp/rodin_arch.pub"'

# 4) critérios de aceite
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/archctl doctor"'
adb -s $S shell 'su -c "/data/adb/arch-enter -c id"'
```

### O que `arch-install termux` faz (universal, com ou sem bootstrap)

- Se `/data/data/com.termux` não existe, tenta instalar o APK (`TERMUX_APK_URL`).
- Se o Termux existe sem bootstrap (`files/home` só com esqueleto), cria `.termux/shell`
  e `chown -R uid:gid /data/data/com.termux/files` inteiro — o app precisa escrever ali
  para extrair o bootstrap (senão dá "Termux bootstrap error 403").
- Se já existe bootstrap/uso prévio: **preserva os dados**, troca só o login shell
  (`~/.termux/shell`, removendo antes se for symlink do `chsh` para não sobrescrever o
  binário alvo), cria `~/.hushlogin` (sem truncar se já existe), `chmod 2755` **por
  último** (o `chown` limpa o setgid e o `login` do Termux exige `[ -G ]`), `chcon`
  `app_data_file`.
- Wrapper: chama `/system/bin/su -c /data/adb/arch-enter` (caminho absoluto — não depende
  do stub `$PREFIX/bin/su` do Termux) e responde `-c` delegando ao sh do Termux.
- Ao abrir o Termux pela primeira vez depois disso, conceda o root no **popup** do
  KernelSU (**Permitir**); ele passa a abrir direto no `zsh` do chroot (`Rodin >`).

**Segurança de montagem do chroot:** o `/data` do Android **não é mais exposto** no
chroot (era bind rw de `/mnt/data-android`; um `--force` extraindo por cima mudou perms
do host e quebrou o Android — corrigido com `unmount_chroot_mounts` antes de extrair).
`/apex` e `/linkerconfig` ficam em rbind (overlayfs NÃO atravessa submounts de APEX — testado:
`cmd` some com ENOENT). `cmd`/`pm` funcionam no chroot sem o bind de `/data`.

## Critérios de aceite (`pc/verify.sh`)

- `su -c id` → `uid=0`.
- `archctl doctor` → `VEREDITO: tudo certo`, `falhas=0`.
- `arch-enter -c id` → `uid=0(root)`, hostname `Rodin`.
- `/data/local/tmp/arch-install.status` → `stage=done`, `rc=0`.
- `/data/arch/usr/bin/zsh`, `/root/.local/bin/OpenCode-Rodin` e symlink `opencode` existem.
- Wrapper do Termux: arquivo regular (não symlink), modo `2755`, contém `arch-enter`;
  `~/.hushlogin` existe.
- sshd do chroot escutando na porta 2222 (ou `arch-sshd status` ok).
- Portal/autoboot (30/12): `/data/arch/usr/bin/tmux`, `/data/arch/usr/local/sbin/rodin-boot`
  e `/data/arch/usr/local/bin/rodin-agentes` presentes; com `AUTOBOOT=1`, depois do boot
  `archctl sessions` mostra a sessão tmux `rodin`; `archctl status --json` traz `edition` e `autoboot`.
- Edição: `archctl edition status` → `cru` ou `agentic` (padrão `agentic`);
  perfis `~/.config/rodin/profile-{cru,agentic}.zsh` e 8 skills `rodin-*` instaladas.
- `getenforce` anotado (Enforcing no rodin; retestar política da versão nova).

## Erros medidos e a correção (o pacote já aplica)

| Sintoma | Causa | Correção |
|---|---|---|
| `Termux bootstrap error 403 … files is not writable` | `files` criado como root antes do primeiro launch | `chown -R uid:gid /data/data/com.termux/files` + `chcon app_data_file` |
| Termux fecha com 127 / "No su program found" | `~/.termux/shell` sem setgid (`login` testa `-G`), `-x /data/adb/arch-enter` (700) falha, ou `su` resolve o stub do Termux | wrapper `2755`, `/system/bin/su` absoluto, `exec /data/adb/arch-enter` |
| Termux existente com `chsh`: zsh/binary do Termux virou lixo | `cat > ~/.termux/shell` seguiu o symlink | `rm -f ~/.termux/shell` antes de escrever (arquivo regular) |
| `arch-install install --force` → `tar: … not under '/data/arch'` | reextrair por cima com symlinks absolutos do rootfs (ex. licenses do vim) | extração via `chroot $R /usr/bin/tar` (symlinks resolvem dentro do chroot) |
| Apps morrem com `selinux_android_setcontext … Invalid argument` | SUSFS v2.4.0 + `ksud sepolicy apply` em runtime (KernelSU-Next #1735 / MR 28) | não aplicar sepolicy em runtime; só no `post-fs-data` do boot; fix definitivo: SUSFS ≥ MR 28 |
| Crash de zygote / tela preta "Phone is starting" / panic com KernelSU | `selinux_hide` ligado + SUSFS antigo (KernelSU-Next #1735, KernelSU #4093, BakaSU #634; fix susfs4ksu MR 28 = `type_value` no SUS_TYPE_HLIST) | manter `selinux_hide` **0** (`ksud feature set selinux_hide 0 && ksud feature save`) e kernel com o fix; o preflight avisa. Este pacote nunca aplica sepolicy em runtime (não usa hot install do ksud) |
| `su` retorna ENOENT para apps | app sem grant / `/data/adb/ksud` ausente | popup Permitir no gerenciador; garantir `ksud`; nunca `ksud profile set` JSON |
| Gerenciador KernelSU "versão/UAPI incompatível" | APK do manager de outro commit do kernel | instalar APK do CI do **mesmo commit** do kernel (ex. `020e3080`) |
| `ksud: not found` em BakaSU | caminho difere | `/data/adb/ksud` ou `/data/adb/ksu/bin/ksud` |
| `resolv.conf: No such file` | symlink pendurado do tarball | `adapt` remove e grava arquivo regular |
| `pacman: Landlock is not supported` | kernel sem CONFIG_SECURITY_LANDLOCK | `DisableSandboxFilesystem` no `pacman.conf` |
| `could not determine cachedir mount point` | chroot é subdiretório de `/data` | `#CheckSpace` no `pacman.conf` |
| `pm`/`cmd` não acham binder | `/dev` do chroot é tmpfs | bind `/dev/binderfs` + `ANDROID_ROOT=/system ANDROID_DATA=/mnt/data-android` + `/system/bin` no PATH |
| `/tmp` enche a RAM | tmpfs do 1.3 | política v3: `/tmp` no disco, `/run` 256M, `/dev/shm` 256M |
| zstd do toybox falha (`error 11`) | zstd CLI quebrado no rodin | rootfs é `.tar.gz` |
| WebUI em branco | webroot em contexto errado | `chcon -R u:object_r:system_file:s0 webroot` |
| `adb: no devices/emulators found` / `error: closed` (USB cai) | cabo/porta instável | repetir `adb devices`; rodar scripts no aparelho (`/data/local/tmp/*.sh`) em vez de quoting inline; pausar reboot durante instalação |
| Reboot por software (`adb reboot`/`svc power reboot`) aparece como `kernel_panic/AP_WDT` no AEE | rotulo do AEE do MTK para reset de AP neste ROM; boot volta em ~25 s e pstore nao muda (dump velho do 6.6.143) | nao conclua a causa pelo rotulo; correlacione boot_id, uptime e pstore |
| Umount de clone do chroot desmonta `/dev/pts`/`/sys/fs/selinux` do host | toybox `mount` ignora `--make-rprivate`; rbind fica `shared:` peer do host | `make_chroot_private()` via `chroot $R /usr/bin/mount --make-rprivate` (util-linux) — o pacote ja faz |
| `arch-enter: Permission denied` depois de `ksud module install` | instalador do ksud extrai scripts 644 | `customize.sh` no zip faz `chmod 755` + guarda no `post-fs-data.sh` |
| `/tmp` do PC dá `EDQUOT` | tmpfs com quota | `TMPDIR=$HOME/.cache/tmp/opencode` |

## Diagnóstico quando algo falha

```sh
adb -s $S shell 'su -c "cat /data/local/tmp/arch-install.status; echo; tail -30 /data/local/tmp/arch-install.log 2>/dev/null"'
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/arch-install status --json"'
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/archctl doctor; sh /data/adb/modules/ArchLinux/bin/archctl logs | tail -40"'
adb -s $S shell 'su -c "sh /data/adb/modules/ArchLinux/bin/archctl sessions; sh /data/adb/modules/ArchLinux/bin/archctl orphans; sh /data/adb/modules/ArchLinux/bin/archctl autoboot status; sh /data/adb/modules/ArchLinux/bin/archctl edition status"'
adb -s $S shell 'su -c "tail -20 /data/adb/ksu/log/sulog-$(date +%F).log 2>/dev/null"'
adb -s $S shell 'su -c "logcat -d -t 400 | grep -i -E "selinux_android_setcontext|FATAL EXCEPTION|Termux" | tail -30"'
adb -s $S shell 'su -c "arch-enter -c "id; hostname; zsh --version" 2>&1"'
```

Para instalações existentes: `bash pc/verify.sh --health` e WebUI → Reparar. Não usar purge nem reextrair automaticamente.

## Auto-update do módulo (KernelSU Next/BakaSU)

O `module.prop` tem `updateJson` apontando para
`https://raw.githubusercontent.com/Deivisan/android-temp/main/update.json`
(version/versionCode/zipUrl/changelog/sha256, gerado por `scripts/build-release.sh`).
O gerenciador compara `versionCode` e oferece atualizar sozinho. Para subir versão:
editar `module/ArchLinux/module.prop` (`version`/`versionCode`), criar release com o zip
(`scripts/build-release.sh` + `gh release create`), atualizar `update.json` (o script gera)
e dar push no `main`.

## Portal, sessões, autoboot e edições (30/12/2026)

- **Detalhes completos:** `docs/PORTAL-SESSOES-AGENTIC.md` (issue #14).
- **App = portal:** cada aba/painel executa `arch-enter -s rodin|rodin-2|...` → `tmux new-session -A`
  no chroot; Force Stop só faz detach e reabrir reanexa (`rodin` na primeira aba). O app não é dono
  do PTY nem do boot. Ajustes do app têm **Limpar sessões órfãs** (`archctl orphans --kill`).
- **Autoboot:** `AUTOBOOT=1` em `module/ArchLinux/config.env`; override em `$MOD/.autoboot` via
  `archctl autoboot on|off|status` ou switch no card **Portal** da WebUI. `service.sh` espera
  `sys.boot_completed` e chama `archctl boot` (montagens + `sshd :2222` + `rodin-boot`).
- **`rodin-boot`** (`/usr/local/sbin/rodin-boot`, zsh): `boot` (padrão), `status`, `restart`,
  `sessions`, `hooks`; cria sessões em `~/.config/rodin/sessions.conf` (default `rodin`) e roda
  hooks `/etc/rodin/boot.d/*.sh`; logs em `/var/log/rodin-boot.log` e `log/boot.log`.
- **Órfãos:** `archctl orphans [--kill]` (lado Android) e `orfas`/`matar-orfas` (zsh) encerram
  processos do chroot com FD em `/dev/pts/N (deleted)` fora do tmux (caso da #14).
- **Edições:** `EDITION` em `config.env` (padrão `agentic`), presa em `~/.config/rodin/edition`
  (preservada em reparos). Troque com `archctl edition cru|agentic` (WebUI/console) ou
  `arch-install install --edition cru`:
  - **Cru** (`profile-cru.zsh`): Arch puro, root, prompt `root@Rodin`, aliases mínimos; sem agente
    (o instalador não baixa OpenCode nessa edição).
  - **Agentic** (`profile-agentic.zsh`): prompt `Rodin >`, `status`, `fetch`/`rodin-fetch`
    (fastfetch vendorizado com logo Arch; fallback ASCII), `projetos`/`pj`, `ssh` que aprende
    contatos + `ssh-contato`/`ssh-chaves` (`~/.config/rodin/ssh/{contatos,fixos,chaves}.tsv`,
    `~/.ssh/config.d/rodin-contatos`), `agentes`/`rodin-agentes` (CLIs oficiais de IA), `sessoes`,
    `orfas`, `servicos`, `oc`, `atualizar`, `ajuda`. OpenCode YOLO (`opencode.jsonc`) com
    `RODIN.md` PT-BR sem cringe (onboarding gradual em `~/.config/rodin/memory/*.md`), 8 skills em
    `~/.config/opencode/skills/rodin-*` e MCPs `telegram`/`android`/`monitor` **desligados**
    (`disabled: true`) sem chaves/sessões — ver skill `rodin-mcp`.
- **Vendor offline** (4 MB em `share/rodin/vendor/overlay`): tmux 3.8_b-1, fastfetch 2.73.1-1,
  libutempter 1.2.3-1, yyjson 0.13.0-1 (hashes/licenças em `share/rodin/vendor/NOTICE.md`);
  `adapt vendor`/`arch-enter` copiam para o chroot; `rootfs/sanitize.sh` remove perfil/memória/
  contatos/chaves antes de gerar rootfs público.
- **Release:** a release pública `v0.1` ainda é a build anterior a estas mudanças (mesmos hashes de
  `docs/RELEASE-0.1.md`). Rebuild de APK/zips + upload pendente; código já no branch
  `feat/rodin-full` (commit `000e1be`). **Não testado no aparelho ainda.**

## Reboot / boot automático

O módulo `ArchLinux` tem `post-fs-data.sh` (mounts/sepolicy e auto-cura do webroot) e
`service.sh`. Depois de `sys.boot_completed`, com `AUTOBOOT=1` (padrão), o `service.sh`
chama `archctl boot`: montagens + `sshd :2222` + `/usr/local/sbin/rodin-boot` (zsh), que
cria as sessões `tmux` persistentes e roda hooks `/etc/rodin/boot.d/*.sh`. Autoboot
desligado: `archctl autoboot off` (arquivo `.autoboot`) ou switch na WebUI. O app ArchLinux é
**só portal**: cada aba/painel roda `arch-enter -s rodin|rodin-2|...` e anexa ao tmux;
Force Stop do app desconecta (detach) sem matar o chroot. Órfãos de PTY morto:
`archctl orphans --kill` (lado Android) ou `orfas`/`matar-orfas` (zsh). Edições:
`archctl edition cru|agentic` (ou `arch-install install --edition cru`). Detalhes em
`docs/PORTAL-SESSOES-AGENTIC.md`.

Só é preciso **um reboot** para validar o boot automático — peça OK ao dono do aparelho
antes de reiniciar. Depois do boot: `archctl doctor`, `cat /data/adb/modules/ArchLinux/log/boot.log`,
`arch-sshd status`, `archctl sessions`.

## Testes offline do repo (PC, sem aparelho)

```sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-config.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-adapt.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-arch-install.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-arch-update.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-customize.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-rodin-portal.sh   # novo: perfis/SSH/skills/boot/edições
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-pc-install.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-pc-preflight.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-pc-verify.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-pc-windows.sh
TMPDIR=$HOME/.cache/tmp/opencode bash tests/test-sanitize.sh
TMPDIR=$HOME/.cache/tmp/opencode bun tests/test-webui.js
# app Kotlin (sem assinar/publicar): JAVA_HOME=.../java-17-openjdk ANDROID_HOME=~/Android/Sdk gradle -p android :app:compileReleaseKotlin --offline
sudo -n env TMPDIR=$HOME/.cache/tmp/opencode bash tests/archlinux-mounts.sh   # precisa root (chroot/mknod)
```

## Estrutura

`module/ArchLinux/` (módulo KSU: `arch-install`, `archctl`, `arch-enter`, `arch-sshd`,
`adapt`, WebUI em `webroot/`, `share/rodin/{profile*.zsh,RODIN.md,opencode.jsonc,skills,memory,sbin/rodin-boot,bin/rodin-agentes,vendor}`),
`pc/` (instaladores Linux/Windows + `verify.sh`), `rootfs/` (sanitize/build),
`scripts/build-release.sh`, `tests/`, `docs/` (inclui `docs/PORTAL-SESSOES-AGENTIC.md`). Release
canônico: `Deivisan/android-temp` release único `v0.1` (ZIPs Lite/Full, APK do app, rootfs e APKs
do Termux) — a build publicada ainda não inclui portal/autoboot/edições (rebuild pendente).

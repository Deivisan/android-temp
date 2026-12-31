# Rodin Linux — Arch Linux ARM em chroot no Android

Módulo KernelSU Next + instaladores de PC para deixar um aparelho Android arm64 com um
**Arch Linux ARM em chroot** (`/data/arch`) pronto para usar — sem PC depois de
instalado, sem tocar em partição de sistema, boot ou bootloader. Testado no POCO X7 Pro
(`rodin`, Android 17); o perfil e a WebUI são universais.

**O que vem no chroot:** root (único usuário, sem senha), hostname **Rodin**, zsh com
perfil próprio (prompt `Rodin >`, atalhos `status`, `fetch`, `projetos`/`pj`, `oc`, `ssh`,
`ssh-contato`, `ssh-chaves`, `agentes`, `sessoes`, `orfas`/`matar-orfas`, `servicos`,
`atualizar`, `c`, `ff`, `s`, `ll`), `tmux`/`fastfetch` vendorizados, `eza bat fd fzf zoxide
ripgrep`, git/gh/curl/openssh, **OpenCode Rodin** (Rust LTS) em `~/.local/bin/opencode`
com `opencode.jsonc` (agente **Rodin** YOLO, modelo free `opencode/deepseek-v4.1-flash-free`,
prompt `RODIN.md`, skills em `~/.config/opencode/skills/`, MCPs prontos e desligados) e a
pasta `~/Projetos` (vazia: clone com `gh` depois de `gh auth login`). Nenhuma chave ou
credencial vem embutida.

**Portal + duas edições:** o app ArchLinux é só um **portal** para sessões `tmux`
persistentes iniciadas pelo KernelSU no boot (`AUTOBOOT=1`, `rodin-boot` em zsh + hooks
`/etc/rodin/boot.d`). Fechar/forçar parada do app não derruba os processos; ao reabrir,
reanexa. `archctl autoboot on|off`, `archctl orphans --kill`, `archctl sessions`. Edição
padrão **Agentic** (zsh + OpenCode + skills + memória/onboarding + `agentes`); edição
**Cru** é só o Arch puro com root (`archctl edition cru|agentic`, ou
`arch-install install --edition cru`). Detalhes em [`docs/PORTAL-SESSOES-AGENTIC.md`](docs/PORTAL-SESSOES-AGENTIC.md) e no resumo didático 0.1 → 0.2 em [`docs/NOVIDADES-0.2.md`](docs/NOVIDADES-0.2.md).

## Requisitos

- Android arm64 (testado em POCO X7 Pro / `rodin`, Android 17), **KernelSU Next** (root via `su`).
- Gerenciador: **KernelSU Next** (testado) ou **BakaSU** — o `ksud` é achado em
  `/data/adb/ksud` ou `/data/adb/ksu/bin/ksud`.
- ≥ 5 GB livres em `/data`.
- Para instalar pelo PC: `adb` no PATH e depuração USB autorizada.

## 0.2 — portal tmux, autoboot, edições Cru/Agentic + app

Na branch `feat/rodin-full`, gere o APK com `bash scripts/build-apk.sh` e os ZIPs com `bash scripts/build-full.sh` (requerem os payloads em `out/`). Esta é a versão atual (release `v0.2`).

1. No Android, instale o ZIP **Lite** (online) ou **Full** (offline) pelo KernelSU e reinicie.
2. Abra a WebUI → **Instalar Arch**. O painel mostra etapas animadas, progresso e log ao vivo; se falhar, mostra diagnóstico copiável. Ao final, o app **ArchLinux** (`com.deivitech.archlinuxrodin`) é instalado automaticamente (a Full usa `payload/archlinux.apk`; a Lite baixa com SHA256).
3. Abra o app **ArchLinux**. A primeira sessão precisa de root: se aparecer "Sessão encerrada", use **Abrir KernelSU → Superusuário → ativar ArchLinux → Reconectar**. Depois, abrir o app cai direto em `Rodin >`.
4. Abas, divisão vertical/horizontal, temas, tamanho de fonte e importação de .ttf/.otf ficam em `+`, `◫` e `⚙`. O console WebUI e o SSH 2222 continuam disponíveis.

**Marca universal:** hostname `Rodin`, prompt zsh `Rodin >`, agente OpenCode `Rodin` (`RODIN.md`) e sem dependências de módulos externos. Ao atualizar um Arch antigo, o reparo migra o perfil automaticamente. O fluxo padrão instala apenas o app ArchLinux; o APK base antigo do Termux continua opcional na Full. O instalador do PC só solicita a integração legada com `--with-termux` (Windows: `-WithTermux`). Essa opção pode gerar avisos do Android e exige autorização de root separada para o app. Não desative o Play Protect. Use `pc/verify.sh --with-termux` para conferir o wrapper, não para provar a concessão de root.

## Versão 0.2 — instalar pelo módulo (WebUI do KernelSU — **sem PC**)

1. Baixe `ArchLinux-Lite-v0.2.zip` (online) ou `ArchLinux-Full-v0.2.zip` (offline) da [release v0.2](../../releases/tag/v0.2).
2. KernelSU Next → **Módulos** → **Instalar de um arquivo** → escolha o zip.
3. Reinicie manualmente quando solicitado pelo gerenciador. Abra a **WebUI** do módulo → **Instalar Arch** (baixa o rootfs pronto do release,
   confere sha256, extrai, adapta e sobe o sshd). A barra mostra o estágio.
4. Toque em **Instalar/Atualizar Termux**. Se o bootstrap estiver ausente, abra o app e repita a configuração. Não desinstale builds existentes.
5. Abra o Termux → autorize o pedido de root do KernelSU (uma vez) → ele entra **direto**
   no Arch, com tudo montado e sem banner.

## Versão 0.2 — instalar pelo PC (Linux ou Windows)

1. Use o ZIP Lite/Full da [release v0.2](../../releases/tag/v0.2) com `pc/install.sh --module-zip ...`.
2. Linux: `./install.sh` — Windows: `install.bat` (requer `adb` no PATH).
3. Flags: `--official` (bloqueado até configurar URL HTTPS e hash confiável), `--local ARQ.tar`
   (offline), `--module-zip ZIP` (sideload do módulo via `ksud module install`),
   `--no-termux`, `--no-module`, `--serial SERIAL`.
4. Diagnóstico antes de instalar: `./preflight.sh` (somente leitura). Verificação: `./verify.sh` (exit 0 = critérios de aceite verdes).
5. O instalador instala/atualiza Termux+API+Styling (baixa do release se faltar e abre
   o Termux uma vez para extrair o bootstrap), instala o módulo (ksud sideload quando há
   `--module-zip` ou `out/ArchLinux-module-*.zip`, senão copia `module/ArchLinux`), cria
   `~/.ssh/rodin_arch` (ed25519), instala a chave no aparelho, roda o motor e imprime
   `ssh -p 2222 -i ~/.ssh/rodin_arch root@IP`.

## Manual (no aparelho, como root)

```sh
sh /data/adb/modules/ArchLinux/bin/arch-install status --json
sh /data/adb/modules/ArchLinux/bin/arch-install install            # rootfs do release
sh /data/adb/modules/ArchLinux/bin/arch-install install --source official
sh /data/adb/modules/ArchLinux/bin/arch-install install --force    # reextrai por cima (pode sobrescrever arquivos; faça backup)
sh /data/adb/modules/ArchLinux/bin/arch-install termux             # wrapper do Termux + .hushlogin
sh /data/adb/modules/ArchLinux/bin/arch-install key add arquivo.pub
sh /data/adb/modules/ArchLinux/bin/arch-install uninstall
```

`archctl doctor|repair|status|logs|test`, `arch-enter`, `arch-sshd start|stop|status`.

## SSH

Porta **2222**, somente chave (`/root/.ssh/authorized_keys`), host keys geradas no
aparelho no install. O instalador de PC cria `~/.ssh/rodin_arch` e a envia.

O zip do módulo segue o formato KernelSU/Magisk (`module.prop` na raiz do zip).
Instalar pelo gerenciador (`ksud module install` / "Instalar de um arquivo") deixa o módulo
em `/data/adb/modules_update/ArchLinux` e aplica no próximo boot; o `pc/install.sh` copia os
arquivos para a pasta ativa e já funciona sem reboot.

## Atualizar o módulo pelo gerenciador (auto-update)

O `module.prop` aponta `updateJson=https://raw.githubusercontent.com/Deivisan/android-temp/main/update.json`
(gerado pelo `scripts/build-release.sh` com version/versionCode/zipUrl/sha256). KernelSU Next /
BakaSU consultam esse JSON: quando a release tiver `versionCode` maior, aparece "Atualizar"
no card do módulo. Para publicar uma versão nova: suba `version`/`versionCode` no
`module.prop`, crie a release com o zip novo e rode `scripts/build-release.sh` para atualizar
o `update.json` (commit no `main`).

## Atualizar / desinstalar

- Atualizar sistema no chroot: `atualizar` (pacman -Syu + checagens) ou `pacman -Syu`.
- Atualizar OpenCode Rodin: release do fork (`Deivisan/opencode-rust-lts`), manual.
- PC: `./uninstall.sh` (ou `uninstall.bat`) preserva `/data/arch`. Purge bloqueado.
- `bash pc/verify.sh --health` testa a instalação atual sem alterar nem exigir o histórico do instalador.

## Problemas comuns (medidos no rodin, 29/12/2026)

| Sintoma | Causa | Correção (o instalador já faz) |
|---|---|---|
| `resolv.conf: No such file` | symlink pendurado do tarball | `rm -f` antes de escrever (arquivo regular) |
| `pacman: Landlock is not supported` | kernel sem `CONFIG_SECURITY_LANDLOCK` | `DisableSandboxFilesystem` no pacman.conf |
| `could not determine cachedir mount point` | chroot é subdiretório de `/data` | `#CheckSpace` |
| `pm`/`cmd` não acham binder | `/dev` do chroot é tmpfs | `mount --bind /dev/binderfs` + `ANDROID_ROOT=/system ANDROID_DATA=/mnt/data-android` + `/system/bin` no PATH |
| Termux fecha com 127 | `~/.termux/shell` sem bit **setgid** (login exige `-G`) e teste `-x /data/adb/arch-enter` falhando (700) | wrapper `chmod 2755`, chama `su -c /data/adb/arch-enter` direto |
| Termux mostra boas-vindas | motd do Termux | `~/.hushlogin` |
| `/tmp` enchendo a RAM | tmpfs do 1.3 | política v3: `/tmp` no disco, `/run` 256M, `/dev/shm` 256M |
| Apps morrem com `selinux_android_setcontext ... failed` depois de instalar/repairar | bug do SUSFS antigo (KernelSU-Next #1735 / susfs4ksu MR 28): `ksud sepolicy apply` **em runtime** + colisão de bucket de types | o pacote **não reaplica sepolicy em runtime** (só no `post-fs-data` do boot); fix definitivo é kernel com SUSFS ≥ MR 28 |
| WebUI em branco | webroot com contexto `adb_data_file` | `chcon -R u:object_r:system_file:s0 webroot` (auto-cura no boot) |

## Notas de segurança (medidas 29/12/2026)

- **/data do Android não é exposto no chroot.** O chroot usa `ANDROID_DATA=/mnt/data-android`
  apontando para um diretório vazio; `cmd`/`pm` continuam funcionando via binder.
  `/system`/`/vendor`/`/product`/`/odm`/`/system_ext` vão por overlay (escritas em tmpfs
  da sessão); `/apex` e `/linkerconfig` ficam em rbind porque overlayfs **não atravessa os
  submounts dos APEX** (testado: `cmd` sumia com ENOENT). Só `/mnt/sdcard` é bind rw
  (storage compartilhado, intencional).
- Antes de qualquer extração//reinstalação o motor desmonta todos os mounts sob
  `/data/arch` (evita gravar metadados no host através dos binds).
- Mantenha `selinux_hide` desligado no KernelSU (causa conhecida de crash de zygote e
  panic com SUSFS antigo: KernelSU-Next #1735, KernelSU #4093, BakaSU #634; fix no
  susfs4ksu MR 28). O `preflight.sh` verifica isso.
- O pacote não usa hot-install do ksud (que reaplica `sepolicy.rule` em runtime);
  a política do módulo é carregada só no boot.

## Limites

- Alvo: `rodin` com Android 17 + KernelSU Next. Não são testados outros aparelhos.
- Nada toca `/system`, `/vendor`, `/boot`, slot, recovery, bootloader ou `fastboot`.
- Rootfs do release: 955 MB (`.tar.gz`, sha256 no `config.env`); fallback oficial:
  desativado por padrão. Para usar `--source official`, configure `OFFICIAL_ROOTFS_URL` (HTTPS) e `OFFICIAL_ROOTFS_SHA256` do mesmo arquivo, obtido de fonte autenticada, no config.env do módulo. Não use o hash calculado de um download não verificado.
- ColorOS sem curl no Android: `pc/install.sh` (inclusive Git Bash) baixa a release no PC com curl, confere SHA256 antes do envio e usa o modo local. Sem curl no PC, use `--local` com um pacote já verificado. Na WebUI o motor usa o wget do BusyBox KSU como alternativa, sempre com SHA256 fixado no módulo.
- `opencode` no chroot usa o modelo free do OpenCode Zen; cota grátis pode esgotar
  ("Free usage limit reached") — configure um provedor quando quiser.

## Estrutura

## Instalar por agente de IA (clone do repo)

Clone o repo num agente com `adb` no PC; o aparelho já tem root (KernelSU Next/BakaSU). O playbook completo (comandos, critérios de aceite, todos os erros
medidos e correções, regras de segurança) está em **[`AGENTS.md`](AGENTS.md)**. Resumo:

```sh
bash pc/preflight.sh          # diagnostico SOMENTE LEITURA (sempre primeiro)
curl -fsSL -o out/ArchLinux-Lite-v0.2.zip \
  https://github.com/Deivisan/android-temp/releases/download/v0.2/ArchLinux-Lite-v0.2.zip
bash pc/install.sh --module-zip out/ArchLinux-Lite-v0.2.zip
bash pc/verify.sh
```

Nesta branch, `pc/install.sh` instala o módulo, configura o Arch e a chave SSH. A integração com Termux é opcional.

```
module/ArchLinux/     módulo KSU v0.2 (archctl, arch-enter, arch-install, adapt,
                      share/rodin/{profile.zsh,RODIN.md,opencode.jsonc}, webroot/index.html)
pc/                   install.sh/uninstall.sh/verify.sh/preflight.sh (Linux) + install.ps1/.bat (Windows)
rootfs/               sanitize.sh + build-rootfs.sh (geram o rootfs adaptado no aparelho)
scripts/              build-release.sh (monta os zips do release)
tests/                testes offline (mounts, adapt, arch-install, webui, pc, verify, sanitize, config)
AGENTS.md             playbook do agente (instalar/consertar do zero, erros medidos)
docs/                 notas
```
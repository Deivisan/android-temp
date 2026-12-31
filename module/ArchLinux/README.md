# Rodin Linux — Arch Linux ARM em chroot no Android

Módulo KernelSU (Next) que mantém o chroot `/data/arch` funcional em Android arm64
(testado no POCO X7 Pro / `rodin`, Android 17). O console padrão é a WebUI; o Termux
é uma integração opcional.

## O que ele faz

| Momento | Ação |
|---|---|
| `post-fs-data.sh` | cria os diretórios do chroot, reaplica a política SELinux e auto-cura o `webroot` (dono/perm/contexto) |
| `service.sh` | `repair` completo (montes + tty + arquivos + webroot) e, com `AUTOBOOT=1`, chama `archctl boot` depois do boot completar (sshd + tmux + `rodin-boot`) |
| botão **Ação** | `doctor` + `repair` + `test` |
| WebUI | painel de saúde, montagens, ações, shell root e card Portal (autoboot, sessões, órfãos, edição Cru/Agentic) |
| boot do chroot | `rodin-boot` (zsh em `/usr/local/sbin/rodin-boot`): cria sessões tmux persistentes e roda hooks `/etc/rodin/boot.d/*.sh` |

### Custo de energia

Além dos scripts de vida curta do módulo no boot, o autoboot sobe o `sshd` do chroot
e um servidor `tmux` com sessões persistentes (sem wake-lock, sem thread de polling).
O app ArchLinux é só portal: fechar ou forçar parada não derruba o tmux; reabrir
reanexa. Com `archctl autoboot off` (ou `.autoboot` = 0) nada inicia no boot e o portal
cria a sessão sob demanda. A WebUI pausa o refresh em segundo plano.

### WebUI em branco — causa e correção

O `WebUIActivity` serve `webroot/` através do `SuFilePathHandler` e registra
`window.ksu`. Se os arquivos do módulo estiverem com contexto SELinux
`adb_data_file` (o que acontece quando o módulo é copiado por `adb push` em
vez de instalado pelo gerenciador), o WebView abre **em branco** e o logcat
mostra:

```
avc: denied { getattr } for path="/data/adb" scontext=u:r:untrusted_app_34 ... tcontext=u:object_r:adb_data_file:s0
E SuFilePathHandler: Error opening the requested path: ...
```

Correção (idempotente, reaplicada a cada boot por `post-fs-data.sh`):

```sh
chown -R 0:0 /data/adb/modules/ArchLinux/webroot
find ... -type d -exec chmod 755 {} +
find ... -type f -exec chmod 644 {} +
chcon -R u:object_r:system_file:s0 /data/adb/modules/ArchLinux/webroot
```

A interface agora é **um único `index.html`** (CSS e JS inline), então não há
requisição extra para `style.css`/`app.js` — menos pontos de falha no asset
loader. O `favicon` é `data:` URI, para não gerar 404 no log.

### SELinux

KernelSU carrega as regras no boot. O módulo não torna o domínio compartilhado permissivo. O wrapper mantém as categorias MLS do aplicativo.

### Montagens

Política canônica e idempotente, aplicada por `archctl`, `arch-enter`, pelo
`mounts.zsh` e pelo gatekeeper `scripts/arch-mounts.sh`:

- `/dev`, `/dev/pts`, `/proc`, `/sys`, `/dev/shm`;
- `/tmp` em disco e `/run` em tmpfs;
- `/system`, `/apex`, `/linkerconfig`, `/mnt/sdcard` (sem bind de `/data`);
- `/vendor`, `/odm`, `/product`, `/system_ext` e `/mnt/vendor-ddk` quando a
  partição de origem existir;
- `selinuxfs` explicitamente em `/sys/fs/selinux` quando o host o expõe.

`/media/sdcard` e `/sdcard` não são mais criados como aliases. O caminho
canônico do storage é `/mnt/sdcard`.

Depois de cada reparo, o marker `/run/.rodin-mounts-ok` (versão 3) só é
gravado se **todos** os pontos da política estiverem montados. O fast path do
Zsh revalida o boot ID, os mountpoints, os tmpfs e o `devpts` do topo antes de
confiar no marker. `try_mount` relê o snapshot imediatamente após o mount:
`rc=0` sem mountpoint é falha, não sucesso.

Temporários usam `mktemp`, modo `0600` e remoção ao sair. Em `arch-enter -c`,
o arquivo é criado na vista do host (`/data/arch/tmp/.arch-cmd.XXXXXX`) e o
Zsh recebe o caminho correspondente do guest (`/tmp/.arch-cmd.XXXXXX`). O
teste inclui um `chroot` real em rootfs isolado para garantir que o guest
consiga abrir o script.

### "tty: ttyname error: Inappropriate ioctl for device"

Origem real: `/etc/profile.d/gpm.sh` executa `$(/usr/bin/tty)` sem redirecionar
stderr. O pty herdado do Termux não tem nó na instância de `devpts` do chroot e
`devpts` recusa `mknod`/bind de outra instância — não há como materializar o nó.
O módulo guarda a **origem** (`2>/dev/null` em `gpm.sh` e `/etc/zsh/zprofile`),
reaplicando a cada boot caso o `pacman` sobrescreva.

## CLI

```sh
archctl status [--json]   # estado (usado pela WebUI)
archctl doctor            # diagnóstico completo, não altera nada
archctl repair            # política + montes + tty + arquivos + webui
archctl mounts            # só remonta
arch-enter --mounts       # valida sem abrir o shell
archctl ttyfix            # guarda do gpm.sh/zprofile
archctl files             # DNS/hosts/TZ/perms
archctl webui             # perms/contexto do webroot
archctl sessions          # sessões tmux + processos dentro do chroot
archctl orphans [--kill]  # lista/encerra processos com PTY morto (issue #14)
archctl boot              # montagens + sshd + rodin-boot (tmux/hooks)
archctl autoboot on|off|status
archctl edition cru|agentic|status
archctl test              # teste funcional de entrada
archctl logs [N]          # últimas linhas dos logs
archctl enter             # entra no chroot (anexa à sessão tmux 'rodin')
arch-enter -s nome        # anexa/cria sessão tmux persistente
arch-enter --raw          # shell cru sem tmux
```

Saída padrão do `repair`/`doctor`:

```
== montagens ==
  [ monta ] /proc montado (proc -)
  [ --    ] /sys ja montado (/data/arch/sys)
  [ FALHA ] /apex falhou (rc=32): mount: permission denied
  412 ms

== resumo ==
  ok=14  montados=N  avisos=0  falhas=1  (634 ms)
  resultado: ATENCAO — 1 falha(s) acima
```

Atalho: `/data/adb/arch-enter [-c "comando"]`.

## Testes isolados

```sh
bash tests/archlinux-mounts.sh
```

O teste usa mountinfo e comandos de mount falsos em diretório temporário: confere
marker, idempotência, `rc=0` sem mountpoint e o temporário `0600` de
`arch-enter -c`. Não monta nada no device.

## Entrada automática no Termux

`~/.termux/shell` → wrapper que faz `su -c /data/adb/arch-enter`, com fallback
para `zsh -l` do Termux se algo falhar (a sessão nunca morre). Argumentos como
`-c "..."` (sonda do `termux-exec` no `login`) passam direto para o zsh.

## Desinstalar

O `uninstall.sh` devolve `~/.termux/shell` para o zsh do Termux e remove os
ganchos. O chroot em `/data/arch` **não** é tocado.

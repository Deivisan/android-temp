# Portal, sessões persistentes, autoboot e edições (Rodin)

> Estado: implementado no repo e testado offline (suíte PC) em 30/12/2026.
> **Não testado no rodin** (aparelho indisponível na sessão); artefatos de release pendentes de rebuild.
> Corrige a issue #14 e antecipa a ideia do app-portal + duas edições (Cru / Agentic).

## 1. Causa da issue #14

O app `com.deivitech.archlinuxrodin` criava o PTY (`TerminalSession`) e rodava `su -c arch-enter`
como filho direto do app. Ao dar Force Stop, o Android derruba o processo do app e fecha o PTY
mestre: os processos do chroot perdem o terminal (`/dev/pts/N (deleted)`). Alguns morrem com
SIGHUP (`agy --remote-control` em 141 ms), outros ficam órfãos (`PPID=1`), e ao reabrir o app
ele não reanexa — só abre outra sessão e acumula órfãos.

## 2. Arquitetura nova (app = portal)

- **tmux persistente no chroot** (binário Arch Linux ARM vendorizado em `share/rodin/vendor/overlay`,
  com libutempter; `adapt vendor` copia para `/data/arch/usr/...` — funciona na Full offline).
- **Boot pelo KernelSU**: `service.sh` → após `sys.boot_completed` e com autoboot ligado →
  `archctl boot` → montagens (`arch-enter --mounts`), `sshd :2222` e `rodin-boot` (zsh) que cria
  as sessões tmux e roda hooks de `/etc/rodin/boot.d/*.sh`.
- **`rodin-boot`** (`/usr/local/sbin/rodin-boot`, zsh): `boot` (padrão), `status`, `restart`,
  `sessions`, `hooks`. Grava `/run/rodin/.boot-ok` e `/var/log/rodin-boot.log`. É o "systemd"
  mínimo projetado em zsh.
- **`arch-enter`**: interativo agora anexa a uma sessão tmux persistente
  (`tmux new-session -A -s <nome> -c /root`): default `rodin`, ou `-s <nome>`; `--raw` dá o shell
  cru sem tmux; `-c "cmd"` e `--mounts` continuam iguais.
- **App**: cada aba/painel executa `arch-enter -s rodin`, `rodin-2`, … O app só é cliente; Force Stop
  desconecta (detach) e reabrir reanexa a `rodin` (a primeira aba). `Ajustes` ganhou o botão
  **Limpar sessões órfãs** (`archctl orphans --kill`).
- **Órfãos**: `archctl orphans [--kill]` (lado Android) e `orfas`/`matar-orfas` (zsh) listam/encerram
  processos do chroot com FDs em `/dev/pts/N (deleted)` fora do tmux. `archctl sessions` mostra
  sessões tmux + processos.
- **Autoboot**: `AUTOBOOT=1` em `config.env`; override em `$MOD/.autoboot` via
  `archctl autoboot on|off|status` ou switch na WebUI. Desligado = nada inicia no boot (sshd/tmux/hooks).
- **WebUI**: card **Portal · sessões** (switch autoboot, Sessões, Limpar órfãs, trocar edição).

## 3. Duas edições

`EDITION` em `config.env` (padrão `agentic`); escolha presa em `/root/.config/rodin/edition` e
preservada em reparos. Troque com `archctl edition cru|agentic` (ou WebUI) / `arch-install install --edition cru`.

- **Cru** (`profile-cru.zsh`): Arch Linux ARM puro no chroot, root, prompt `root@Rodin`, aliases
  mínimos; sem OpenCode/skills/memória carregados (e o instalador não baixa OpenCode nessa edição).
- **Agentic** (`profile-agentic.zsh`): zsh completo, OpenCode Rodin (YOLO, `RODIN.md`, skills),
  memória/onboarding e atalhos/instaladores. Prompt `Rodin >` e perfil em PT-BR.

### Agentic — o que vem pronto

- **`RODIN.md`**: prompt PT-BR direto, sem cringe; onboarding gradual em `~/.config/rodin/memory/`
  (`MEMORY.md`, `USER.md`, `DEVICE.md`, `PROJETOS.md`, `APRENDIZADOS.md`, `.onboarded`), regras de
  segurança (nunca `/system`/partições/bootloader; externos só com ok; sem segredos), nota do limite
  grátis do OpenCode Zen.
- **`opencode.jsonc`**: agente `rodin` primário, modelo `opencode/deepseek-v4.1-flash-free`,
  permissões YOLO (`* allow`), `mcp.servers` prontos e **desligados** (`telegram`, `android`,
  `monitor`) sem chaves/sessões; skill `rodin-mcp` explica como ligar.
- **Skills** em `~/.config/opencode/skills/` (catálogo): `rodin-dispositivo`, `rodin-sessoes`,
  `rodin-servicos`, `rodin-ssh`, `rodin-projetos`, `rodin-agentes`, `rodin-mcp`, `rodin-memoria`.
- **Atalhos/funções** (sem referências a DevSan/Kazuma; marca Rodin):
  - `status` (modelo, Android/SDK/build, kernel/SoC, bateria, RAM/swap, uptime, rede, Arch/edição/pacotes, disco, tmux/sshd).
  - `fetch`/`rodin-fetch`: logo Arch em pirâmide — `fastfetch` vendorizado (fallback ASCII próprio).
  - `projetos`/`pj`, `oc`, `atualizar`, `sessoes`, `orfas`/`matar-orfas`, `servicos`, `ajuda`.
  - **SSH**: o wrapper `ssh` aprende contatos ao conectar (resolvendo user/host/porta/chave via
    `ssh -G`) e grava em `~/.config/rodin/ssh/contatos.tsv` → gera `~/.ssh/config.d/rodin-contatos`
    (Include em `~/.ssh/config`). `ssh-contato add/ls/rm/renomear/sync` (com `--fixo` para presets
    que o aprendizado não sobrescreve); `ssh-chaves`/`chaves`; `ssh-chave nova <nome>` e wrapper
    `ssh-keygen` que registra cada chave salva em `chaves.tsv` (nome/fingerprint/comentário).
  - `agentes`/`rodin-agentes`: instala CLIs oficiais (OpenCode já incluso, Claude Code, Codex CLI,
    Gemini CLI, Crush, Aider) via instaladores oficiais/bun; sem chaves embutidas.
- **`rodin-boot`** e **hooks** `/etc/rodin/boot.d/*.sh`.

## 4. Comandos úteis

```sh
# lado Android (console/WebUI/adb su)
sh /data/adb/modules/ArchLinux/bin/archctl boot
sh /data/adb/modules/ArchLinux/bin/archctl autoboot on|off|status
sh /data/adb/modules/ArchLinux/bin/archctl edition cru|agentic|status
sh /data/adb/modules/ArchLinux/bin/archctl sessions
sh /data/adb/modules/ArchLinux/bin/archctl orphans --kill
sh /data/adb/modules/ArchLinux/bin/arch-install install ... --edition agentic

# dentro do chroot
rodin-boot status   # ou: servicos
tmux ls
orfas ; matar-orfas
status
fetch
agentes
```

## 5. Testes offline (30/12/2026)

- `tests/test-rodin-portal.sh` (novo): sintaxe dos perfis/scripts, sem devsan/kazuma, JSONC válido
  do `opencode.jsonc`, 8 skills com frontmatter, contatos/chaves SSH (HOME temporário), dispatcher
  cru/agentic, presença de autoboot/edition/orphans/boot no `archctl`, `tmux new-session -A`.
- `tests/test-adapt.sh`: atualizado (perfis, edição preservada, memória do usuário não sobrescrita,
  vendor tmux/fastfetch, skills, scripts, opencode sem chave).
- Suítes existentes: test-config, test-arch-install, test-arch-update, test-customize, test-pc-*,
  test-sanitize, test-webui — todas verdes.
- `gradle :app:compileReleaseKotlin --offline` verde (app compila).

## 6. Pendências / não testado

- Testar no rodin: Force Stop com processo rodando dentro do tmux → reabrir app → mesmo processo vivo;
  botão Limpar órfãs; autoboot no boot; edição Cru/Agentic; `status`/`fetch`/SSH/`agentes` reais.
- Rebuild de APK/zips `v0.1` + hashes/docs (ou bump para 0.2) e publicação da release — aguardando
  o dono decidir versão/publicação (APK novo tem o mesmo versionCode 1 até lá; instalar com `-r`).
- Ligar MCPs reais quando o Deivi fornecer os servidores (telegram/android/monitor virtual) —
  `opencode.jsonc` já tem as entradas desligadas e a skill `rodin-mcp`.
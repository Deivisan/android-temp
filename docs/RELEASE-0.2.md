# ArchLinux 0.2 — portal tmux, autoboot, edições Cru/Agentic e IA pessoal

Arch Linux ARM em chroot universal no Android, com root. Módulo flasheável via KernelSU e derivados (KernelSU Next, FinaSU, BakaSU…), com app ArchLinux 0.2 (`com.deivitech.archlinuxrodin`, versionCode 2).

## Novidades da 0.2

- **App = portal / issue #14 corrigida:** as sessões vivem em `tmux` persistente no chroot (`rodin`, `rodin-2`, …), iniciado pelo KernelSU no boot (`archctl boot` → `rodin-boot` em zsh). Force Stop/fechar o app só faz detach; reabrir reanexa. `archctl orphans --kill`, `orfas`/`matar-orfas` e botão **Limpar sessões órfãs** nos Ajustes do app para PTYs mortos.
- **Autoboot:** `AUTOBOOT=1` (padrão); `archctl autoboot on|off|status` e switch no card **Portal** da WebUI. `rodin-boot` cria sessões e roda hooks em `/etc/rodin/boot.d/*.sh`.
- **Duas edições:** **Cru** (Arch puro, root, prompt `root@Rodin`, sem agente) e **Agentic** (padrão: zsh caprichado, OpenCode YOLO, `RODIN.md` PT-BR sem cringe, onboarding gradual + memória em `~/.config/rodin/memory/`, 8 skills `rodin-*`, `agentes`/`rodin-agentes`, `status`, `fetch`/fastfetch, `sessoes`, `orfas`, SSH com contatos/chaves aprendidos, `projetos`/`pj`, `servicos`, `ajuda`). Troque com `archctl edition cru|agentic` (WebUI) ou `arch-install install --edition cru`.
- **MCPs prontos e desligados** no `opencode.jsonc` (`telegram`, `android`, `monitor`), sem chaves/sessões; skill `rodin-mcp` para ligar.
- **Vendor offline:** tmux 3.8_b-1, fastfetch 2.73.1-1, libutempter 1.2.3-1, yyjson 0.13.0-1 (`share/rodin/vendor/overlay`, licenças em `vendor/NOTICE.md`).
- Inclui as correções das issues #5–#13 da 0.1 (rootfs 20261230, deepseek-v4.1-flash-free, busybox wget, WebUI, hashes).
- **Validação:** suíte offline no PC verde (`tests/test-rodin-portal.sh`, `test-adapt.sh`, `test-arch-install.sh`, `test-arch-update.sh`, `test-customize.sh`, `test-pc-*`, `test-sanitize.sh`, `test-webui.js`) e `compileReleaseKotlin`. **Ainda não testado fisicamente no rodin** (aparelho indisponível) — issue #14 segue aberta até o teste.

## Zips

- **ArchLinux-Lite-v0.2.zip** — instala o módulo e baixa o rootfs (~911 MB), o app 0.2 e o Termux do release v0.2 (online).
- **ArchLinux-Full-v0.2.zip** — módulo com tudo incluído (rootfs + app + payloads), instala sem internet.

## Atualização automática (KernelSU)

- Lite: `module.prop` → `updateJson` = `main/update.json` (Lite zip + SHA256).
- Full: `module.prop` → `updateJson` = `main/update-full.json` (Full zip + SHA256).
- Módulo 0.2 (versionCode 2) sobe em cima de 0.1 (versionCode 1) pelo gerenciador.

## Artefatos (release v0.2)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `ArchLinux-app-v0.2.apk` | 9301437 | `9e296cdc9c03b700b52840706a1dceb16bc373b027a54f6751bae99acd65baac` |
| `ArchLinux-Lite-v0.2.zip` | 1762394 | `30c442415ccd483c865290e80b1582a748cc5d135b194b7d92b627cb0f8fd070` |
| `ArchLinux-Full-v0.2.zip` | 1020607843 | `1aac7ab0787fc5524a093b1cebce50d9e31ff6382c488e7df1a1994c597567ec` |
| `rootfs-archlinuxarm-rodin-20261230.tar.gz` | 971118704 | `ce75b8b5befb068c5a2afc2cedc8db154dfba970beb9659cfaf7ab00c72a743a` |
| `termux-0.119.0-beta.3-arm64.apk` | 35738948 | `3bb969df2400d884ccb929b7d79cc76861f291c98942c401e12408d734a460f3` |
| `termux-api-0.54.1.apk` | 8860469 | `9e94ee452f9483ac80bfce2556b54645255a3809455ca044dc98221003be452e` |
| `termux-styling-0.32.1.apk` | 36256058 | `df607437476581c40d94ce6a222ca900e35163fdb0ac7dde3e2eb8cdcda18e08` |

- APK assinado v2 (cert SHA-256 `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`).
- Versões: app 0.2 (versionCode 2); módulo 0.2-lite/0.2-full (versionCode 2); `config.env` com URLs do release `v0.2` e hashes fixados (OPENCODE_URL segue no release `opencode-rust-lts` v0.1).
- `update.json`/`update-full.json` com `version=0.2`, `versionCode=2`.

## Como instalar

1. KernelSU → Módulos → instalar o zip Lite ou Full → reiniciar.
2. WebUI → **Instalar Arch** (a Full instala offline no primeiro boot; a Lite baixa do release v0.2). O app ArchLinux 0.2 é instalado ao final.
3. Abra o app (portal) → autorize root no KernelSU → cai em `Rodin >` na sessão tmux `rodin`.
4. Opcional: card **Portal** da WebUI para autoboot, sessões/órfãos e edição Cru/Agentic.

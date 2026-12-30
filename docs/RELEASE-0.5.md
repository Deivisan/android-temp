# ArchLinux 0.5 — Arch Linux ARM no Rodin (app + módulo)

Único release ativo do projeto. Contém o módulo KernelSU (Lite online e Full offline), o app **ArchLinux** 0.5 (`com.deivitech.archlinuxrodin`, versionCode 5) e os payloads usados pela instalação online.

## O que tem nesta versão

- Módulo ArchLinux 0.5 (`0.5-lite` / `0.5-full`, versionCode 500): chroot Arch Linux ARM em `/data/arch`, WebUI com console root, diagnóstico, reparo, SSH 2222 e OpenCode-Rodin.
- App ArchLinux 0.5 nativo (Kotlin/Compose + terminal-emulator/view do Termux, PTY JNI, root via `su`), prompt `Rodin >`, abas, divisão até 4 painéis, temas, fontes, teclas extras.
- Sudo sem senha: `root ALL=(ALL:ALL) NOPASSWD: ALL`, `%wheel ALL=(ALL:ALL) NOPASSWD: ALL`, `@includedir /etc/sudoers.d`.
- Overlay de root: **Abrir gerenciador root** (KernelSU, KernelSU Next, FinaSU, BakaSU, Magisk, APatch) e **Reconectar** (fecha o app e deixa notificação; um toque reabre num processo novo com root, porque o KernelSU só libera `su` para processo nascido após a permissão).
- **Atualizar Arch** na WebUI (`arch-update`): consulta o último release, atualiza o chroot com `pacman -Syu`, baixa o ZIP da edição, confere SHA256, instala o módulo via `ksud module install` e o APK novo.
- Logo oficial centralizado no ícone adaptativo, no topo do app, no ícone da WebUI e no banner; mensagens do módulo no instalador mais limpas.
- Autoinstalação do app ao fim da instalação do Arch (Full usa `payload/archlinux.apk`; Lite baixa deste release e confere SHA256).

## Artefatos (release `v0.5`)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `ArchLinux-app-v0.5.apk` | 9285057 | `c7d8b2cf2dd8eb676340d725c1b13e9ea775026ba8482b256aac20d43a866cfa` |
| `ArchLinux-Lite-v0.5.zip` | 131016 | `d469924d9a571411469337a164afcd45d7c74d19616632b0b22ae6d582126a6b` |
| `ArchLinux-Full-v0.5.zip` | 1000173824 | `ea8a17567b32926bad1704c6cb5959c2ec523f8bce93b336cc7cf7accb17a574` |
| `rootfs-archlinuxarm-rodin-20261229.tar.gz` | 954921916 | `77a9c9a2170b10d67aa223a6e645d023497995ae857d390d287284da076c0723` |
| `termux-0.119.0-beta.3-arm64.apk` | 35738948 | `3bb969df2400d884ccb929b7d79cc76861f291c98942c401e12408d734a460f3` |
| `termux-api-0.54.1.apk` | 8860469 | `9e94ee452f9483ac80bfce2556b54645255a3809455ca044dc98221003be452e` |
| `termux-styling-0.32.1.apk` | 36256058 | `df607437476581c40d94ce6a222ca900e35163fdb0ac7dde3e2eb8cdcda18e08` |

- APK assinado em v2; certificado SHA-256 `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`.
- `payload/archlinux.apk` da Full confere com `ArchLinux-app-v0.5.apk`.
- URLs internas (`config.env`): Lite baixa rootfs, Termux (opcional) e app deste mesmo release `v0.5`.

## Instalar do zero

1. Baixe o ZIP **Lite** (online) ou **Full** (offline) e instale pelo KernelSU; reinicie.
2. Abra a WebUI → **Instalar Arch** (a Full não usa rede). Ao final o app **ArchLinux** é instalado automaticamente.
3. Abra **ArchLinux**. Se aparecer “Sessão encerrada”, toque em **Abrir gerenciador root** → **Superusuário** → ative **ArchLinux** → **Reconectar**. Um toque na notificação reabre o app no shell `Rodin >`.
4. Para atualizar depois: WebUI → **Atualizar Arch** (ou `arch-update` no shell do chroot).

## Validação

- `tests/test-webui.js`, `tests/test-customize.sh`, `tests/test-adapt.sh`, `tests/test-config.sh`, `tests/test-arch-install.sh`, `tests/test-arch-update.sh`, `check-full.sh` (Lite/Full, payloads e hashes) passaram.
- `tests/archlinux-mounts.sh` não roda nesta máquina (`mknod` sem permissão); não é regressão.
- No aparelho (POCO X7 Pro, rodin) ficaram validados em RC9/RC10: sudo sem senha, Reconectar por notificação, gerenciador root abrindo, `arch-update` RC8→RC9 e o app 1.0.x abrindo em `Rodin >`. O APK 0.5 é o mesmo código do 1.0.2 com a etiqueta de versão 0.5.

# ArchLinux 0.1 — release inicial

Arch Linux ARM em chroot universal no Android, com root. Módulo flasheável via KernelSU e derivados (KernelSU Next, FinaSU, BakaSU…), com app ArchLinux 0.1 (com.deivitech.archlinuxrodin, versionCode 1).

## Zips

- **ArchLinux-Lite-v0.1.zip** — instala o módulo e baixa o rootfs (~911 MB) e o app do release v0.1 (online).
- **ArchLinux-Full-v0.1.zip** — módulo com tudo incluído (rootfs + app + payloads), instala sem internet.

## Atualização automática (KernelSU)

- Lite: `module.prop` → `updateJson` = `main/update.json` (Lite zip + SHA256).
- Full: `module.prop` → `updateJson` = `main/update-full.json` (Full zip + SHA256).
- O gerenciador root (KernelSU/derivados) consulta esse JSON e oferece a atualização quando `versionCode` sobe. O `arch-update` da WebUI também atualiza chroot (`pacman -Syu`) + módulo + app pelo GitHub.

## Artefatos (release v0.1)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `ArchLinux-app-v0.1.apk` | 9301441 | `fd09131127e7257d11f3f8dffc8b09c15b8c6a0510172ce433f699abcf76c65a` |
| `ArchLinux-Lite-v0.1.zip` | 212876 | `47e6f69e0b2685b4dd035afdbe53ce6cb9739b5252518f2ee29fec705e135bae` |
| `ArchLinux-Full-v0.1.zip` | 1016467639 | `20ee1714de07e909c82f191c87b155656911c60a6715ad51204bbe2911ab0347` |
| `rootfs-archlinuxarm-rodin-20261230.tar.gz` | 971118704 | `ce75b8b5befb068c5a2afc2cedc8db154dfba970beb9659cfaf7ab00c72a743a` |
| `termux-0.119.0-beta.3-arm64.apk` | 35738948 | `3bb969df2400d884ccb929b7d79cc76861f291c98942c401e12408d734a460f3` |
| `termux-api-0.54.1.apk` | 8860469 | `9e94ee452f9483ac80bfce2556b54645255a3809455ca044dc98221003be452e` |
| `termux-styling-0.32.1.apk` | 36256058 | `df607437476581c40d94ce6a222ca900e35163fdb0ac7dde3e2eb8cdcda18e08` |

- APK assinado v2 (cert SHA-256 `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`).
- Versões: app 0.1 (versionCode 1); módulo 0.1-lite/0.1-full (versionCode 1); `config.env` com URLs do release `v0.1` e hashes fixados.

## Correções pós-issues

- rootfs reprocessado (20261230): sem perfis legados nem hostname antigo; OpenCode configurado com o modelo grátis `opencode/deepseek-v4.1-flash-free` e nota no RODIN.md para limite gratuito do Zen (rede/IP, `/connect`, `/new`); issues #5–#13 corrigidas.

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
| `ArchLinux-app-v0.1.apk` | 9285057 | `b42eb4134b0ed5c7388b352f35f59f231d86bddfa48cd2ad047a5389a2aee4a6` |
| `ArchLinux-Lite-v0.1.zip` | 131012 | `2c8268ae749e94748b2c8744d4769f9e787da1dc5a2fc7c547229493cfc3e815` |
| `ArchLinux-Full-v0.1.zip` | 1000173910 | `9fd8cd49e971f7b360d7f5898955641c872968916c549dc7587f186ad6601a1b` |
| `rootfs-archlinuxarm-rodin-20261229.tar.gz` | 954921916 | `77a9c9a2170b10d67aa223a6e645d023497995ae857d390d287284da076c0723` |
| `termux-0.119.0-beta.3-arm64.apk` | 35738948 | `3bb969df2400d884ccb929b7d79cc76861f291c98942c401e12408d734a460f3` |
| `termux-api-0.54.1.apk` | 8860469 | `9e94ee452f9483ac80bfce2556b54645255a3809455ca044dc98221003be452e` |
| `termux-styling-0.32.1.apk` | 36256058 | `df607437476581c40d94ce6a222ca900e35163fdb0ac7dde3e2eb8cdcda18e08` |

- APK assinado v2 (cert SHA-256 `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`).
- Versões: app 0.1 (versionCode 1); módulo 0.1-lite/0.1-full (versionCode 1); `config.env` com URLs do release `v0.1` e hashes fixados.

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
| `ArchLinux-Lite-v0.1.zip` | 212637 | `97cf468bc7cb5b0caa76840e2fb70a9ba19a75cc2f19e30379acb5eaa6ceece2` |
| `ArchLinux-Full-v0.1.zip` | 1000270441 | `9038a4a0248526b2b22e5dbc8088973208fcfcad543427087599c298a59091b4` |
| `rootfs-archlinuxarm-rodin-20261229.tar.gz` | 954921916 | `77a9c9a2170b10d67aa223a6e645d023497995ae857d390d287284da076c0723` |
| `termux-0.119.0-beta.3-arm64.apk` | 35738948 | `3bb969df2400d884ccb929b7d79cc76861f291c98942c401e12408d734a460f3` |
| `termux-api-0.54.1.apk` | 8860469 | `9e94ee452f9483ac80bfce2556b54645255a3809455ca044dc98221003be452e` |
| `termux-styling-0.32.1.apk` | 36256058 | `df607437476581c40d94ce6a222ca900e35163fdb0ac7dde3e2eb8cdcda18e08` |

- APK assinado v2 (cert SHA-256 `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`).
- Versões: app 0.1 (versionCode 1); módulo 0.1-lite/0.1-full (versionCode 1); `config.env` com URLs do release `v0.1` e hashes fixados.

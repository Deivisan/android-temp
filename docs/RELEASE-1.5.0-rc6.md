# Rodin Linux 1.5.0 RC6 — app ArchLinux + autoinstalação

Candidata na branch `feat/rodin-full`; `v1.4.1` continua estável. O módulo ArchLinux instala o chroot, o console WebUI, SSH e agora também o app **ArchLinux**.

## O que mudou

- **App ArchLinux** nativo (Kotlin + Jetpack Compose), package `dev.deivisan.archlinux`, versão 1.0.0 (versionCode 1), minSdk 26, targetSdk 37, arm64-v8a.
- Terminal com engine `terminal-emulator`/`terminal-view` do Termux (Apache 2.0, código vendorizado com aviso de licença), PTY nativo JNI e sessão root direta em `/data/adb/arch-enter`.
- O clique/abertura cai direto no shell com prompt **`Rodin >`** (sem onboarding bloqueante).
- Abas, divisão vertical/horizontal (até 4 painéis), botão **×** em cada painel dividido para fechar aquele painel (inclusive a outra tela), barra de teclas extras (ESC/TAB/CTRL/ALT/SHIFT/setas/HOME/END/PGUP/PGDN/atalhos), clipboard e teclado físico. Saída normal (código 0) de um painel dividido fecha só aquele painel; a última sessão mostra “Nova sessão”.
- Ajustes: 4 temas (Arch Dark, AMOLED, Dracula, Paper), tamanho de fonte 8–32 dp, monospace/Sans/Serif, importação de `.ttf`/`.otf` do aparelho, toggle da barra de teclas.
- Renderização acelerada por hardware (Canvas nativo do Android, sem WebView).
- Corrigida a digitação lenta: entrada char-based do Termux, notificação imediata de `onTextChanged` para redraw do `TerminalView` e conversão correta de tamanho de fonte (dp → px no `setTextSize`).
- Overlay de sessão encerrada orienta a liberar root no KernelSU e oferece **Abrir KernelSU** e **Reconectar**.
- **Autoinstalação:** na instalação nova do Arch, a etapa `terminal` (98%) instala o APK automaticamente. Falha do app não desfaz o Arch.
  - **Full offline:** usa `payload/archlinux.apk` com SHA256 fixado; nunca tenta rede.
  - **Lite online:** baixa do release HTTPS, confere SHA256 e instala com `pm install -r -S`.
  - Se o app já está instalado com versão igual/maior, replica; não reinstala após desinstalação do usuário em reparo.
  - O módulo **não** concede root: o app pede `su`; se o KernelSU não exibir pedido, abra **KernelSU → Superusuário → ArchLinux** e ative, depois **Reconectar**.

## Artefatos (branch `feat/rodin-full`, 30/12/2026)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `out/ArchLinux-app-v1.0.0.apk` | 9284881 | `1b92b2d5d7cbb1dd1b40ac2861f284e6de7e2fd8e4f7d95acf3650475f19587b` |
| `out/ArchLinux-Lite-v1.5.0-rc6.zip` | 131801 | `d2b54ba93d076b4ea74e79ee127892f3e2ce28e4b6d93d101172613230e71475` |
| `out/ArchLinux-Full-v1.5.0-rc6.zip` | 1000165603 | `4b7afc3cf7fe6a262d1c073853a0a2746baa8c66f475ea90b5477ab48a90146b` |

- APK assinado em v2; certificado SHA-256: `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`.
- Chave de assinatura fora do repositório público: `~/.config/rodin/archlinux-release.keystore` (backup necessário para atualizações futuras).
- `payload/archlinux.apk` dentro da Full confere com o APK acima (`unzip -p ... | sha256sum`).
- Assinatura/API do app: `apksigner verify` OK, `zipalign -P 16` OK (16 KiB aligned).

## Validação executada

- `tests/test-*.sh`, `bun tests/test-webui.js`, `tests/archlinux-mounts.sh` e `tests/check-full.sh` passaram. PowerShell apenas estático (`pwsh` ausente).
- **Full RC6 offline do zero** no POCO X7 Pro (autoinstalação validada no mesmo motor; o ZIP final foi verificado por `check-full` e pelo hash do payload): módulo anterior removido, reboot, `/data/arch` movido para backup, sem Termux, Wi-Fi e dados móveis desligados, sem rota IPv4/IPv6. `ksud module install` do ZIP Full, reboot, `arch-install install` (mesmo motor do botão WebUI): `extract` 65% → `adapt` 80% → `repair` 94% → `terminal` 98% → `done` 100% `rc=0`; 17/17 montagens; SSH ativo; `pm path dev.deivisan.archlinux` presente; `versionCode=1`, `targetSdk=37`.
- APK final instalado por `pm install -r` e aberto no aparelho: prompt `Rodin >` visível; `id` digitado via entrada do sistema retornou `uid=0(root)`; abas, divisão, botão × de fechar painel e saída normal testados; tema/arquivos compilados.
- Root do app: no KernelSU Next medido, a liberação é pela lista **Superusuário → ArchLinux → ativar**; depois **Reconectar**. O overlay do app tem botão **Abrir KernelSU**.
- **A digitação lenta foi corrigida**: antes o `TerminalView` recebia 14 px em vez de ~38 px (126 linhas, render pesado) e não era avisado de `onTextChanged`; agora renderiza ~23–42 linhas, usa `shouldEnforceCharBasedInput=true` e recebe redraw imediato.
- Testes do app não incluem instrumentação Android automatizada em aparelho; a validação foi por instalação real + screenshots/OCR + comandos ADB. Não testado: importação de fonte personalizada no aparelho, rotação, BakaSU, ColorOS, 16 KiB pages.

## Instalar do zero (para o Deivi)

1. Baixe a release `v1.5.0-rc6` (ou use `out/ArchLinux-Full-v1.5.0-rc6.zip`).
2. Remova módulo/app antigos se houver; reinicie; no KernelSU instale o ZIP **Full** (offline) ou **Lite** (online) e reinicie.
3. Abra a WebUI → **Instalar Arch** (a Full não usa rede). Ao final o app **ArchLinux** é instalado automaticamente.
4. Abra **ArchLinux**. Se aparecer "Sessão encerrada", toque em **Abrir KernelSU** → **Superusuário** → ative **ArchLinux** → volte e toque em **Reconectar**. Na próxima abertura o clique cai direto em `Rodin >`.
5. Para personalizar: ⚙ → tema, tamanho, fonte e teclas extras.

## Limitações

- Root novo exige autorização manual no gerenciador KernelSU (não há auto-concessão).
- O app ainda não registra foreground service; morte do processo encerra a sessão PTY; layout/tema/fonte persistem.
- A Full ainda leva o APK base antigo do Termux como payload opcional; o fluxo padrão não o instala.
- `libghostty-vt` e renderer próprio continuam como spike futuro; a engine atual é Apache 2.0 do terminal-emulator/view.
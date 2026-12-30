# Rodin Linux 1.5.0 RC10 — app ArchLinux (com.deivitech.archlinuxrodin)

Candidata na branch `feat/rodin-full`; `v1.4.1` continua estável. A RC10 traz o app ArchLinux 1.0.2 (versionCode 3) e os ícones corrigidos: botão que abre qualquer gerenciador root (KernelSU, FinaSU, BakaSU, Magisk, APatch), "Reconectar" que fecha e reabre o app sozinho quando o KernelSU só libera su em processo novo, mensagens de instalação do módulo mais limpas e o atualizador (`arch-update`) com botão **Atualizar Arch** na WebUI.

## O que mudou

- **App ArchLinux** nativo (Kotlin + Jetpack Compose), package `com.deivitech.archlinuxrodin`, versão 1.0.2 (versionCode 3), minSdk 26, targetSdk 37, arm64-v8a.
- Terminal com engine `terminal-emulator`/`terminal-view` do Termux (Apache 2.0, código vendorizado com aviso de licença), PTY nativo JNI e sessão root direta em `/data/adb/arch-enter`.
- O clique/abertura cai direto no shell com prompt **`Rodin >`** (sem onboarding bloqueante).
- Abas, divisão vertical/horizontal (até 4 painéis), botão **×** em cada painel dividido para fechar aquele painel (inclusive a outra tela), barra de teclas extras (ESC/TAB/CTRL/ALT/SHIFT/setas/HOME/END/PGUP/PGDN/atalhos), clipboard e teclado físico. Saída normal (código 0) de um painel dividido fecha só aquele painel; a última sessão mostra “Nova sessão”.
- Ajustes: 4 temas (Arch Dark, AMOLED, Dracula, Paper), tamanho de fonte 8–32 dp, monospace/Sans/Serif, importação de `.ttf`/`.otf` do aparelho, toggle da barra de teclas.
- Renderização acelerada por hardware (Canvas nativo do Android, sem WebView).
- Corrigida a digitação lenta: entrada char-based do Termux, notificação imediata de `onTextChanged` para redraw do `TerminalView` e conversão correta de tamanho de fonte (dp → px no `setTextSize`).
- Overlay de sessão encerrada orienta a liberar root no gerenciador e oferece **Abrir gerenciador root** (detecta KernelSU, KernelSU Next, FinaSU, BakaSU, Magisk e APatch — inclusive por rótulo do app) e **Reconectar**.
- **Reconectar sem fechar na mão:** o KernelSU Next marca o processo no nascimento; um processo que nasceu com root negado nunca executa `su` (exit 1), só um processo novo. O botão tenta reconectar e, se falhar, fecha o app e deixa uma notificação; um toque nela abre o app num processo novo já com root. (O Android 15+ bloqueia o app de trazer a própria UI do background, por isso a notificação em vez de reabrir sozinho.)
- **Ícones centralizados:** o logo oficial do Arch estava deslocado para a direita (bbox do SVG oficial em `(105.83, 99.71)`, não `(96, 96)`). Corrigidos o foreground adaptativo (centro 54,00×54,00), o logo do topo (96×96), o `icon.svg/png` da WebUI (A em x=96; medido 95,5) e o banner (`banner.svg/png`, logo a 60 px da borda e centro vertical 150).
- **Atualizar Arch (WebUI):** cartão **Atualizações** mostra a versão instalada e a última do GitHub (`arch-update --check`). O botão **Atualizar Arch** roda em segundo plano: monta/repara o chroot (`archctl mounts`/`repair`), atualiza os pacotes com `pacman -Syu`, baixa o ZIP da edição atual (Full ou Lite) do último release, confere o SHA256 pelo SHA256SUMS, instala o módulo com `ksud module install`, instala o APK novo do módulo e pede reinício. Também disponível no shell do chroot como `arch-update [--chroot-only|--module-only|--check|--force]`.
- **Mensagens do módulo** no instalador mais curtas e legíveis (sem texto verboso).
- **Autoinstalação:** na instalação nova do Arch, a etapa `terminal` (98%) instala o APK automaticamente. Falha do app não desfaz o Arch.
  - **Full offline:** usa `payload/archlinux.apk` com SHA256 fixado; nunca tenta rede.
  - **Lite online:** baixa do release HTTPS (`v1.5.0-rc10`), confere SHA256 e instala com `pm install -r -S`.
  - Se o app já está instalado com versão igual/maior, replica; não reinstala após desinstalação do usuário em reparo.
  - O módulo **não** concede root: o app pede `su`; se o KernelSU não exibir pedido, abra **KernelSU → Superusuário → ArchLinux** e ative, depois **Reconectar**.

## Artefatos (branch `feat/rodin-full`, 30/12/2026)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `out/ArchLinux-app-v1.0.2.apk` | 9285057 | `7af1c33cb787949913bf9d67bbabc9bdf501718aa52ec1a57e185aa648e35031` |
| `out/ArchLinux-Lite-v1.5.0-rc10.zip` | 131021 | `978b647b3b6df605991fdc56fe5e50ee851ac5218b0ec6c53d4a992396573e65` |
| `out/ArchLinux-Full-v1.5.0-rc10.zip` | 1000173802 | `2049ac9f8598aadab6c87d1b074111b5ce85b839377f5081e68fc4aeaac55a7b` |

- APK assinado em v2; certificado SHA-256: `4dc4c85028948c7640cfdf6089bbddb4a8657ef41aef8cc2493ce281704fe9c6`.
- Chave de assinatura fora do repositório público: `~/.config/rodin/archlinux-release.keystore` (backup necessário para atualizações futuras).
- `payload/archlinux.apk` dentro da Full confere com o APK acima (`unzip -p ... | sha256sum`).
- Assinatura/API do app: `apksigner verify` OK, `zipalign -P 16` OK (16 KiB aligned).

## Validação executada

- `tests/test-*.sh`, `bun tests/test-webui.js`, `tests/archlinux-mounts.sh` e `tests/check-full.sh` passaram. PowerShell apenas estático (`pwsh` ausente).
- **Full RC10 offline do zero** no POCO X7 Pro (autoinstalação validada no mesmo motor; o ZIP final foi verificado por `check-full` e pelo hash do payload): módulo anterior removido, reboot, `/data/arch` movido para backup, sem Termux, Wi-Fi e dados móveis desligados, sem rota IPv4/IPv6. `ksud module install` do ZIP Full, reboot, `arch-install install` (mesmo motor do botão WebUI): `extract` 65% → `adapt` 80% → `repair` 94% → `terminal` 98% → `done` 100% `rc=0`; 17/17 montagens; SSH ativo; `pm path` do package instalado (RC6: `dev.deivisan.archlinux`; RC10: `com.deivitech.archlinuxrodin`) presente; `versionCode=1`, `targetSdk=37`.
- RC10: `Reconectar` testado no aparelho no cenário exato (root negado → liberar no KernelSU → tocar Reconectar): o app fecha, a notificação aparece e um toque nela abre o shell `Rodin >` com zsh rodando sem fechar/reabrir manualmente. `Abrir gerenciador root` abriu o KernelSU Next.
- RC10: `arch-update --check` e `arch-update --chroot-only` rodados no aparelho: `instalado: v1.5.0-rc8 | github: v1.5.0-rc8`, `pacman -Syu` OK, `stage=done rc=0`.
- `adapt user` aplicado ao Arch vivo: `sudo -n id` passou a retornar `uid=0(root)` com `rc=0`; teste offline `tests/test-adapt.sh` cobre root/wheel NOPASSWD.
- APK da RC6 (mesmo código de UI) instalado por `pm install -r` e aberto no aparelho: prompt `Rodin >` visível; `id` digitado via entrada do sistema retornou `uid=0(root)`; abas, divisão, botão × de fechar painel e saída normal testados; tema/arquivos compilados. O APK RC10 foi verificado com `aapt dump badging` (`com.deivitech.archlinuxrodin`, label `ArchLinux`) e `apksigner verify`; não foi reaberto no aparelho após a troca de package/ícone.
- Root do app: no KernelSU Next medido, a liberação é pela lista **Superusuário → ArchLinux → ativar**; depois **Reconectar**. O overlay do app tem botão **Abrir KernelSU**.
- **A digitação lenta foi corrigida**: antes o `TerminalView` recebia 14 px em vez de ~38 px (126 linhas, render pesado) e não era avisado de `onTextChanged`; agora renderiza ~23–42 linhas, usa `shouldEnforceCharBasedInput=true` e recebe redraw imediato.
- Testes do app não incluem instrumentação Android automatizada em aparelho; a validação foi por instalação real + screenshots/OCR + comandos ADB. Não testado: importação de fonte personalizada no aparelho, rotação, BakaSU, ColorOS, 16 KiB pages.

## Instalar do zero (para o Deivi)

1. Baixe a release `v1.5.0-rc10` (ou use `out/ArchLinux-Full-v1.5.0-rc10.zip`).
2. Remova módulo/app antigos se houver; reinicie; no KernelSU instale o ZIP **Full** (offline) ou **Lite** (online) e reinicie.
3. Abra a WebUI → **Instalar Arch** (a Full não usa rede). Ao final o app **ArchLinux** é instalado automaticamente.
4. Abra **ArchLinux**. Se aparecer "Sessão encerrada", toque em **Abrir KernelSU** → **Superusuário** → ative **ArchLinux** → volte e toque em **Reconectar**. Na próxima abertura o clique cai direto em `Rodin >`.
5. Para personalizar: ⚙ → tema, tamanho, fonte e teclas extras.

## Limitações

- Root novo exige autorização manual no gerenciador KernelSU (não há auto-concessão).
- O app ainda não registra foreground service; morte do processo encerra a sessão PTY; layout/tema/fonte persistem.
- A Full ainda leva o APK base antigo do Termux como payload opcional; o fluxo padrão não o instala.
- `libghostty-vt` e renderer próprio continuam como spike futuro; a engine atual é Apache 2.0 do terminal-emulator/view.
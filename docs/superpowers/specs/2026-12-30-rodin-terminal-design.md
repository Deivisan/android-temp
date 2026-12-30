# Rodin Terminal + autoinstalação — desenho proposto

> Status: **aprovado e implementado na RC6** (app ArchLinux, package `com.deivitech.archlinuxrodin`, autoinstalação ligada na instalação nova).
> Base: `android-temp` 30/12/2026; ver `docs/RELEASE-1.5.0-rc6.md`.
> Regra desta frente: nada de conceder root automaticamente, desativar Play Protect, usar bypass de targetSdk ou tocar em partições do Android.

## Intenção

Dar ao Rodin um terminal Android próprio, instalado junto com o Arch Linux pelo próprio módulo KernelSU, para que o usuário possa sair aos poucos do Termux sem perder o chroot, o SSH ou o console da WebUI.

O app deve ser útil já na primeira abertura: explicar o pedido de root, detectar se o Rodin Linux existe, abrir uma sessão PTY real com o prompt `Rodin >`, oferecer abas/divisões e mostrar diagnóstico quando algo falhar.

## O que existe hoje

- `/data/adb/modules/ArchLinux` instala e repara o chroot em `/data/arch`.
- A WebUI tem console root de **comandos pontuais** via `ksu.exec`; não mantém PTY nem sessão interativa.
- SSH na porta 2222 funciona sem depender do Termux.
- `share/rodin/profile.zsh` define `Rodin >`, hostname `Rodin` e o perfil zsh.
- `share/rodin/RODIN.md` é o agente OpenCode **Rodin**.

## Objetivos

- App nativo arm64, sem WebView como terminal principal.
- Uma ou mais sessões PTY persistentes com `zsh` no chroot, reais, redimensionáveis e com `SIGWINCH`.
- Prompt `Rodin >` e agente OpenCode `Rodin` no primeiro uso.
- Abas e divisões em tiling, com foco, redimensionamento e atalhos.
- Renderização acelerada por GPU e desempenho medido no aparelho, não presumido.
- Onboarding e diagnóstico em português, erros copiáveis e acionáveis.
- Instalação automática pelo módulo: Lite baixando o APK assinado e verificando SHA256; Full carregando o APK no payload offline.
- root concedido **somente** quando o usuário autorizar no KernelSU; o módulo instala o APK, nunca grava allowlist/root.

## Não objetivos

- Substituir o Linux, o OpenSSH ou a WebUI.
- Rodar sem KernelSU.
- Suportar apk em arquitetura x86 ou kernels de 16 KiB sem validação própria.
- Implementar todos os protocolos de terminal no primeiro dia.
- Depender de Play Store, de serviços em nuvem ou de rede para abrir uma sessão já instalada.
- Reinstalar o app silenciosamente depois que o usuário o desinstalar.

## Abordagens consideradas

### A — Nativo Compose + `terminal-emulator`/`terminal-view` + PTY próprio (recomendada para começar)

Kotlin + Jetpack Compose; engine/renderizador `terminal-emulator` e `terminal-view` (Apache 2.0, origem Termux, versão fixada e NOTICE); PTY em C/JNI próprio baseado no padrão `forkpty/openpty`; sessão em foreground service; autorização root pelo KernelSU em pedido explícito; árvore de abas/divisões em Compose.

- **Prós:** engine Android madura, caminho mais curto para uma sessão funcional, licença Apache 2.0, controle nativo de PTY/IME/teclado, bom encaixe com Compose e tiling.
- **Contras:** engine é uma View clássica no início; protocolos modernos precisam ser auditados; GPU existe via Canvas acelerado, mas há tuning e benchmark pela frente.
- **Riscos:** `terminal-emulator` pode não cobrir todos os casos modernos; foreground service e root em Android 17 precisam de teste real; 16 KiB pages só se houver lib nativa — alinhar e testar.

### B — Nativo Compose + `libghostty-vt` via Zig/NDK + renderer próprio

Engine C moderna (`libghostty-vt`) compilada para `arm64-v8a` e encapsulada por JNI; UI, fontes, grade, seleção, IME e pintura próprios.

- **Prós:** teto técnico maior, estado de tela/scrollback/teclado/mouse/paste/search/kitty graphics, ABI C estável; renderer pode ser desenhado para GPU desde o início.
- **Contras:** não há artefato Android pronto; exige Zig/NDK, cross-compile, pipeline reprodutível e renderer inteiro; esforço e risco muito maiores.
- **Uso proposto:** spike paralelo com critérios objetivos depois que a Fase A estiver usável; só migrar se ganhar em desempenho/conformidade.

### C — Casca Compose + WebView + xterm.js

UI web offline em WebView e ponte JS para PTY/root nativo.

- **Prós:** prototipagem rápida de abas e terminal; xterm.js maduro.
- **Contras:** o PTY/root continua nativo; soma ciclo de vida de WebView, IME, seleção, acessibilidade e uma superfície de ataque JS com acesso root; performance de GPU não é automática.
- **Decisão:** rejeitada como terminal principal.

## Decisões propostas (o construtor pode ajustar sem mudar o produto)

| Tema | Proposta |
|---|---|
| Nome visível | **Rodin** (terminal) |
| package/applicationId | `dev.deivisan.rodin` (ajustável antes do primeiro release assinado) |
| Linguagem/UI | Kotlin + Jetpack Compose; sem WebView no caminho principal |
| Engine inicial | `terminal-emulator` + `terminal-view` fixados em `third_party/` com Apache 2.0/NOTICE |
| Sessão | foreground service + `libsu`/su explícito; PTY nativo; reconexão ao Activity |
| Processo da sessão | `/system/bin/su -c /data/adb/arch-enter` dentro do PTY, com `TERM`, `HOME`, `PATH` e `LANG` definidos |
| minSdk/targetSdk | minSdk 26; compile/target no API estável mais recente disponível no SDK local (>=36); nunca bypass de targetSdk |
| ABI | `arm64-v8a`; libs nativas alinhadas a 16 KiB mesmo com kernel atual de 4 KiB |
| Licenças | Apache 2.0 do terminal + NOTICE; nenhum código GPL do app Termux fora das exceções Apache |
| Relatório | diagnóstico local, copiável; sem telemetria automática |

## Fluxo do app

1. **Abertura/onboarding**: boas-vindas curtas, estado do Android e do módulo ArchLinux.
2. **Root**: botão "Solicitar acesso root" executa uma sonda `su -c id`; o KernelSU mostra o pedido. Negado/timeout → instruções, sem repetir em loop nem tentar em background. Aprovado → continua.
3. **Arch**: verifica `/data/adb/arch-enter` e `/data/arch/usr`. Ausente → explica e oferece abrir a WebUI do módulo; presente → segue.
4. **Sessão**: cria PTY e executa `arch-enter`; mostra `Rodin >`. Abas/divisões, teclado auxiliar (Esc/Ctrl/Alt/Tab/setas), clipboard e teclado físico.
5. **Diagnóstico**: botão que copia estado (root, versão do módulo, `archctl status --json`, últimas linhas de log) para compartilhar.

## Abas, tiling e sessões

- Árvore binária de painéis (split horizontal/vertical), foco por toque/atalho, alça de redimensionamento, largura mínima legível.
- Cada aba contém uma árvore de painéis; fechar painel devolve espaço ao irmão; última aba fecha a sessão.
- Sessões sobrevivem à rotação e ao ir para segundo plano enquanto o serviço estiver ativo; ao voltar, a UI reconecta ao mesmo PTY.
- Persistir apenas layout/configuração (não o conteúdo do scrollback por padrão). "Nova sessão" e "Encerrar sessão" explícitos.

## Renderização e desempenho

- Fase A: `terminal-view` com aceleração de hardware do Android ligada; repintura por dano; cache de métricas; sem JS/WebView no caminho de desenho.
- Metas medidas no rodin: abertura até prompt em menos de 2 s (Arch já montado), eco de tecla < 50 ms p95, 60 fps durante saída contínua (`yes`/log grande) e uso de memória estável em scrollback longo. Falha vira tuning ou reavaliação da engine, não promessa.
- Fase B (spike): compilar `libghostty-vt` para arm64 e comparar conformidade, taxa de quadros, memória e tamanho do APK; migrar apenas com ganho mensurável.

```text
+---------------------------------------------+
| Rodin        [sessão 1] [+]        ⋮       |
+------------------------+--------------------+
| Rodin > uname -m       | Rodin > ls -la     |
| aarch64                | total ...          |
|                        |                    |
+------------------------+--------------------+
|  ESC  CTRL  ALT  TAB  ← ↓ ↑ →  PGUP  PGDN   |
+---------------------------------------------+
```

## Autoinstalação pelo módulo ArchLinux

### Pacote e assinatura

- APK de release assinado (APK Signature Scheme v2+, chave guardada fora do repositório público; backup no cofre privado do Deivi).
- `config.env` ganha: `TERMINAL_PACKAGE`, `TERMINAL_VERSIONCODE`, `TERMINAL_APK_URL`, `TERMINAL_APK_SHA256`, `TERMINAL_SIGNER_SHA256`.
- Full incorpora `payload/rodin-terminal.apk`; Lite não incorpora para continuar pequena.

### Quando instalar

- **Instalação nova do Arch**: depois de reparo/sshd e do chroot saudável, o módulo instala o terminal automaticamente (padrão da instalação). Falha do app não desfaz o Arch; fica um aviso/erro acionável na WebUI para tentar de novo.
- **Full offline**: usa somente o payload; se ausente/SHA inválido, avisa e não tenta rede.
- **Lite online**: baixa com TLS, confere SHA256 em arquivo temporário root 0600, instala e apaga o temporário.
- **Reparo/atualização**: só atualiza se o package já estiver instalado e a versão do pacote for maior; não reinstala se o usuário desinstalou (fica o botão manual "Instalar app").
- **Nunca** desinstala dados do app, nunca usa `-d`/downgrade, nunca usa bypass de targetSdk nem desliga Play Protect.

### Instalação atômica

- Preferir sessão `cmd package install-create -r -S <tamanho>` → `install-write` → `install-commit`, capturando `Success` ou `Failure [MOTIVO]`; `install-abandon` em falha.
- Confirmar com `pm path <package>` e versão instalada.
- Falhas tratadas com mensagem própria:
  - SHA divergente: apaga arquivo, mostra esperado/obtido, oferece tentar de novo.
  - Assinatura divergente: para, explica o conflito; não remove o app existente.
  - Verificação/Play Protect: mostra o erro real, não contorna.
  - SDK baixo/espaço: mensagens específicas.
- O app instalado continua sem root até o usuário autorizar o pedido `su` no KernelSU. O módulo não executa `ksud profile set` nem grava allowlist.

### WebUI

- Card próprio **Rodin Terminal**: versão instalada, estado, botão **Abrir app** (via `am start`), **Instalar/Atualizar** manual e último erro copiável.
- Durante a instalação do Arch, a etapa final mostra "Rodin Terminal: instalado" ou o motivo de não ter instalado, sem esconder o sucesso do Arch.
- O console WebUI continua existindo; o app passa a ser o terminal interativo padrão.

## Ferramentas de construção

- O PC tem Java 27, mas não tem Gradle/Kotlin/Android SDK/NDK. Instalar SDK command-line tools, platform e build-tools em `~/Android/Sdk` ou `~/.cache/rodin-android/` (nunca em `/tmp`), com Gradle wrapper fixado.
- Se Java 27 não for compatível com o AGP escolhido, usar um JDK compatível (17/21) via toolchain, sem mexer no Java do sistema.
- Bun continua sendo o runtime dos scripts/testes do repositório; o build Android é Gradle.
- Chave de assinatura: nunca no repositório público; armazenar/backupear no repositório privado de chaves do DeiviHome ou local `~/.config/rodin/`.
- CI/local build deve conferir certificado com `apksigner verify --print-certs` e gravar SHA256/versão em `config.env` do pacote antes de fechar Lite/Full.

## Critérios de aceite

- Instalar APK em aparelho limpo (sem app anterior), abrir, autorizar root no KernelSU e chegar a `Rodin >`.
- Negar root: onboarding explica e permite tentar depois; nenhum loop.
- Sem Arch instalado: app explica e abre a WebUI; não trava.
- PTY: `id -u` = 0, `hostname` = Rodin, resize muda linhas/colunas, sair e reconectar.
- Abas/divisões: duas sessões simultâneas, rotação, foco e fechamento sem órfãos.
- Autoinstalação: Lite online e Full offline do zero; atualização mantém dados; assinatura diferente falha sem desinstalar; APK ausente na Full não usa rede; usuário que desinstalou não é reinstalado automaticamente.
- Nenhuma concessão de root pelo módulo; nenhuma alteração de Play Protect; nenhuma partição do Android tocada.
- Testes de concorrência de PTY, memória e frame rate no rodin; relatório com o que foi medido e o que não foi.

## Ordem de entrega

1. Esqueleto do app + root explícito + PTY + uma sessão com `Rodin >` (teste no rodin).
2. Onboarding/diagnóstico + foreground service/reconexão + teclado auxiliar.
3. Abas/divisões/tiling + persistência de layout.
4. Integração de autoinstalação Lite/Full + card na WebUI + testes.
5. Benchmark de GPU; spike `libghostty-vt`; decisão de migração.

## Decisões de detalhamento (proposta do construtor)

- **Vida das sessões:** sobrevivem a rotação, troca de app e segundo plano enquanto o serviço/processo estiver vivo. Se o processo morrer ou o pacote for atualizado, a sessão fecha; o layout persistido recria shells novos e vazios, sem fingir reconexão ao PTY perdido. Persistir PTY através de morte de processo exigiria um host privilegiado separado, fora do escopo inicial.
- **Publicação do APK:** assets assinados da release pública `Deivisan/android-temp` no GitHub, com URL, versão, SHA256 e certificado atualizados no `config.env` do módulo no mesmo build. O servidor de download é HTTPS público; o SHA256 fixado localmente é a âncora de integridade.
- **Comportamentos mínimos do terminal:** `zsh` com prompt `Rodin >`, TUI do OpenCode, vim/htop, truecolor, bracketed paste, mouse SGR e Unicode largo. Kitty graphics e protocolos raros ficam para a avaliação da engine B; se a engine A não passar nos mínimos, a migração deixa de ser spike e vira requisito.
- **applicationId:** `dev.deivisan.rodin` é a proposta; fica congelado no primeiro release assinado.
- **Autoinstalação:** ligada por padrão em instalação nova do Arch; não persiste como opt-out (reparo não reinstala app removido pelo usuário), e a WebUI sempre oferece botão manual.

## Em aberto para o dono

1. Nome do app na gaveta: **Rodin** ou **Rodin Terminal**? (proposta: Rodin)
2. applicationId: `dev.deivisan.rodin` está bom? (precisa ser estável para sempre depois do primeiro release)
3. A autoinstalação deve ser sempre ligada na instalação nova ou ter um interruptor na WebUI? (proposta: ligada por padrão na instalação nova e botão manual depois)
4. Para começar a implementar agora, prefere a abordagem **A** (Compose + engine Apache + PTY próprio), com **B** como spike posterior, ou quer avaliar **B** antes?
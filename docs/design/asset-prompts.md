# Kit de assets do ArchLinux (Rodin) — prompts para geração em lote

## Direção visual

- Paleta: fundo `#0B0F14`, painel `#111A25`, azul Arch `#1793D1`, ciano `#45C8FF`, texto `#E7EEF7`, linhas `#2A4055`.
- Estilo: terminal/desenvolvedor premium, escurão, brilho azul discreto, arestas limpas, leitura de ícone em tamanho pequeno, **sem texto** (exceto quando indicado; texto exato será aplicado depois em vetor para não sair errado).
- Marca: logo oficial do Arch Linux (o “A” estilizado), sempre centralizado, sem inclinação, sem deformar, com margem de segurança de 25% no ícone adaptativo.
- Nunca colocar chaves, código real, dados pessoais ou nomes de terceiros.
- Para imagens com transparência, gerar em PNG; para os mestres, 1024×1024 (ícones/ilustrações), 1600×800 (banner), 1600×600 (cabeçalho de ajustes).

## Quantos assets inteligentes?

**12 assets lógicos** (8 ilustrações/bitmaps mestres + 4 derivados vetoriais/automáticos). Cada bitmap vira 5 densidades Android (mdpi/hdpi/xhdpi/xxhdpi/xxxhdpi) quando aplicado como PNG, então o total de arquivos gerados pode passar de 50 — mas você gera apenas os mestres.

| # | Asset | Formato mestre | Uso |
|---|---|---|---|
| 1 | Ícone adaptativo (foreground) | PNG 1024×1024 transparente | Launcher; logo oficial centralizado em zona segura |
| 2 | Ícone monocromático | PNG 1024×1024 transparente, branco puro | Ícones temáticos Android 13+ |
| 3 | Splash emblem | PNG 1024×1024 | Abertura Android 12+ (ou fundo do splash) |
| 4 | Banner de release | PNG 1600×800 | GitHub release / README |
| 5 | Cabeçalho de ajustes | PNG 1600×600 | Topo do bottom sheet de configurações |
| 6 | Ilustração “Arch ausente” | PNG 1024×1024 | Sessão quando `/data/arch` não existe |
| 7 | Ilustração “Root pendente” | PNG 1024×1024 | Overlay KernelSU/Superusuário |
| 8 | Ilustração “Sessão encerrada” | PNG 1024×1024 | Fim normal de sessão |
| 9 | Banner WebUI | PNG 1000×300 | Banner do módulo ArchLinux |
| 10 | Ícone WebUI | PNG 512×512 | Ícone do módulo WebUI |
| 11 | Logo do topo do app | vetor (SVG/VectorDrawable) | Já é oficial; pode ser recolorido sem bitmap |
| 12 | Ícone de notificação/atalho | vetor 24dp | Monocromático, derivado do símbolo |

## Prompts dos mestres (inglês para geradores de imagem)

Use o mesmo estilo/paleta em todos para manter unidade. Cole cada bloco como um pedido separado.

### 1. Ícone adaptativo — `icon-master.png` (1024×1024, transparente)

```
Create a premium Android app icon master for an app called ArchLinux, 1024x1024 PNG with transparent background. Use the official Arch Linux logo mark (stylized asymmetric A shape) as the central subject, perfectly upright and centered, never rotated or skewed, occupying about 46% of the canvas height with generous safe margins. Crisp vector-like white mark with a very subtle cyan (#45C8FF) rim light on one edge. No text, no letters other than the mark. No background (transparent). Flat dark-tech developer aesthetic, sharp edges, minimal, no drop shadow outside the mark, no watermark, no extra symbols, no mockup, no phone frame.
```

### 2. Ícone monocromático — `icon-monochrome.png` (1024×1024, transparente)

```
Monochrome Android themed icon asset, 1024x1024 PNG with transparent background. Solid pure white silhouette of the official Arch Linux logo mark, upright, centered, filling about 46% of the height with wide margins. No gradients, no glow, no text, no background, no outline, no decorations. Crisp, high contrast, vector-style, readable at 24px.
```

### 3. Splash emblem — `splash-emblem.png` (1024×1024)

```
Dark premium splash screen emblem for ArchLinux terminal app, square 1024x1024. Centered official Arch Linux mark in frosted white with a fine cyan rim, floating above a subtle rounded terminal window silhouette with a tiny prompt caret (no text). Deep navy-black background #0B0F14 with soft radial Arch-blue #1793D1 glow behind the mark, thin grid lines very faint in the corners. Minimal, futuristic, elegant, high contrast, no words, no letters, no logos other than the Arch mark, no watermark, no phone frame.
```

### 4. Banner de release — `banner-release.png` (1600×800)

```
Wide release banner 1600x800 for ArchLinux terminal app. Dark background #0B0F14 with layered subtle navy panels and a soft Arch-blue #1793D1 radial glow on the right. On the left, a crisp white official Arch Linux logo mark inside a dark rounded-square tile; on the right, an abstract terminal pane with glowing cyan prompt caret and a few generic code-like horizontal bars (not real text). Clean premium developer aesthetic, sharp vector-like shapes, generous negative space for a title to be overlaid later. No written words, no numbers, no watermark, no people, no phone mockup.
```

### 5. Cabeçalho de ajustes — `header-settings.png` (1600×600)

```
Abstract header banner 1600x600 for the settings sheet of a dark terminal app. Deep navy #111A25 background with a soft horizontal Arch-blue #1793D1 gradient wave, thin circuit/terminal-grid lines, a faint oversized Arch Linux mark watermark on the far right at low opacity, and a subtle cyan glow. Minimal, premium, no text, no buttons, no people, no watermark, no mockup; safe for white text overlay on the left.
```

### 6. Ilustração “Arch ausente” — `empty-no-arch.png` (1024×1024)

```
Friendly dark-mode empty-state illustration 1024x1024: a small round terminal window with a disconnected plug or a ghosted Arch Linux logo inside, soft cyan and Arch-blue accent lights, deep #0B0F14 background, subtle rounded card shapes. Clean modern vector illustration with gentle gradients, enough negative space, no text, no sad faces, no clutter, no watermark, no mockup. Convey “install the Linux environment to begin” through a terminal + missing-module metaphor.
```

### 7. Ilustração “Root pendente” — `empty-root.png` (1024×1024)

```
Dark-mode security/permission illustration 1024x1024 for a terminal app: a shield combined with a terminal prompt caret and a small Arch Linux mark, glowing cyan #45C8FF keyhole or padlock integrated subtly, deep #0B0F14 background, Arch-blue #1793D1 highlights, clean glossy-but-flat vector style, centered composition, no text, no letters, no numbers, no watermark, no people, no realistic UI screenshot.
```

### 8. Ilustração “Sessão encerrada” — `empty-closed.png` (1024×1024)

```
Minimal dark-mode illustration 1024x1024 for a closed terminal session: an empty rounded terminal window with a blinking cursor line fading out, a small Arch Linux mark floating above it, deep #0B0F14 background, subtle blue/cyan glow, calm and neutral mood (not an error), clean flat vector-like shapes, no text, no letters, no numbers, no watermark, no people, no mockup.
```

### 9. Banner WebUI — `webui-banner.png` (1000×300)

```
Compact horizontal banner 1000x300 for the ArchLinux KernelSU module WebUI. Dark slate/navy background #0B0F14 to #0E1A26, official Arch Linux mark in cyan on the left, soft circuit/terminal grid pattern, Arch-blue accent glow on the right. Leave clean space for the title “Arch Linux” to be rendered separately in vector. Sharp, modern, not noisy; no text or fake letters, no watermark, no phone frame.
```

### 10. Ícone WebUI — `webui-icon.png` (512×512)

```
Square WebUI icon 512x512: rounded-square deep blue gradient background from #1793D1 to #0B5F8A, centered official Arch Linux logo mark in crisp white, very subtle inner highlight, no text, no border outside the rounded square, no watermark, premium app-icon finish, readable at 48px.
```

## Regras de aplicação em lote

- Gerar primeiro 1, 2, 3, 6, 7, 8 (essenciais para o app) e 4, 5, 9, 10 (marca/WebUI).
- Converter/redimensionar com `rsvg-convert`/`ffmpeg` (não usar `/tmp`; usar `~/.cache/tmp/opencode`).
- Aplicar ícone adaptativo: foreground 108dp (safe zone central 66dp), background sólido `#1793D1` ou mestre próprio; gerar `ic_launcher.png` 48/72/96/144/192 para launcher legado e `ic_launcher_foreground.png` 432×432 para xxxhdpi.
- Não substituir o logo oficial por versão gerada se ela distorcer o “A”; em caso de dúvida, usar o SVG oficial (já embutido) e só usar IA para fundo/brilho/ilustração.
- Manter os arquivos-fonte em `android/app/src/main/assets/brand/` ou `docs/design/` para reaplicar sem perder os mestres.

## Centralização do logo oficial (medido)

O `pathData` do logo Arch tem bbox `x 22.75..188.91`, `y 16.62..182.81` (166,16 × 166,19); centro real `(105.83, 99.71)`, não `(96, 96)`. Para centralizar em qualquer viewport V e escala s: `translateX = V/2 - 105.83*s`, `translateY = V/2 - 99.715*s`.

Aplicado na RC10:
- `ic_launcher_foreground.xml` (108dp, s=0.3): `translate(22.25, 24.09)` → centro 54,00 × 54,00.
- `ic_arch_logo.xml` (192): grupo `translate(-9.83, -3.72)` → centro 96 × 96.
- `webroot/icon.svg` (192, s=0.72): `translate(19.8, 14.2)` → A em x=96, acima do texto Rodin; `icon.png` regerado (centro medido 95,5/96).
- `webroot/banner.svg` (1000×300, s=0.75): `translate(42.94, 75.2)` → padding esquerdo 60 e centro vertical 150; `banner.png` regerado.

Status dos mestres: **nenhum PNG de IA gerado ainda** (1–10 pendentes). Vetoriais atuais já corrigidos e aplicados.

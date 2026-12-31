# ArchLinux 0.2 — o que mudou desde a 0.1 (explicação didática)

> Quem instalou a **0.1** e atualiza para a **0.2** ganha: app-portal com sessões persistentes, autoboot pelo KernelSU, duas edições (**Cru** e **Agentic**), skills, memória/onboarding, SSH com contatos, instalador de agentes de IA e MCPs prontos (desligados). Tudo offline continua funcionando na Full; a Lite baixa o rootfs do release v0.2.

## 0.1 → 0.2 em uma olhada

| | 0.1 🐣 | 0.2 🚀 |
|---|---|---|
| App ArchLinux | terminal direto: o PTY era do app | **portal**: anexa a sessões `tmux` persistentes |
| Force Stop do app | podia derrubar ou deixar sessão órfã | só faz **detach**; ao abrir, reanexa à sessão `rodin` |
| Boot | `sshd` subia no boot | **autoboot**: monta + `sshd` + sessão tmux + hooks (`rodin-boot`) |
| Perfis | um perfil só (zsh + OpenCode) | duas edições: **Cru** (Arch puro, root) e **Agentic** (IA pessoal) |
| Órfãos | sem comando | `archctl orphans --kill`, `orfas`/`matar-orfas` e botão no app |
| Skills | não existiam | **8 skills** catalogadas (`rodin-*`) |
| Memória | não existia | markdowns em `~/.config/rodin/memory/` + onboarding gradual |
| MCPs | não vinham | `telegram`, `android`, `monitor` prontos e **desligados** no `opencode.jsonc` |
| SSH | `ssh` simples | `ssh` aprende contatos + chaves (`ssh-contato`, `ssh-chaves`) |
| Extras | — | `status`, `fetch` (fastfetch/logo Arch), `agentes`, vendor `tmux`/`fastfetch` |
| WebUI | instalar/reparar/atualizar | + card **Portal**: autoboot, sessões, limpar órfãos, edição |

## Skills da edição Agentic 🧰

Ficam em `~/.config/opencode/skills/rodin-*/SKILL.md`; o OpenCode carrega cada uma quando a tarefa combina.

| Emoji | Skill | Para que serve | Exemplos de gatilho |
|---|---|---|---|
| 🩺 | `rodin-dispositivo` | Estado e diagnóstico do aparelho e do Arch: modelo, Android, kernel, bateria, RAM, disco, rede, pacotes, logs. | “como está a bateria/memória/rede?”, lentidão, antes de investigar falha |
| 🧵 | `rodin-sessoes` | Portal `tmux`: listar/anexar/desanexar, reattach após Force Stop, matar órfãos (PTY morto), autoboot. | “minha sessão caiu”, “o app fechou e perdi o processo”, `tmux`, `orfas` |
| ⚙️ | `rodin-servicos` | Boot e serviços: `rodin-boot` (zsh), hooks em `/etc/rodin/boot.d`, `archctl` no lado Android, logs do boot, autoboot on/off. | “o Arch não subiu”, “quero um hook no boot”, autoboot, sshd |
| 🔐 | `rodin-ssh` | Contatos SSH que o `ssh` aprende ao conectar + `~/.ssh/config.d/rodin-contatos`, catálogo de chaves, gerar/registrar chave. | “salva esse servidor”, “qual chave uso nesse host?”, `ssh-contato`, `ssh-chaves` |
| 📁 | `rodin-projetos` | `~/Projetos`, `projetos`/`pj`, clonar com `gh`, git local (status/diff/commit/push) e atalhos (`gs`, `gd`, `gc`…). | “abre o repo X”, “clona”, “faz commit/diff”, “organiza os projetos” |
| 🤖 | `rodin-agentes` | Instalar CLIs oficiais de agentes de IA (`opencode` já incluso; `claude`, `codex`, `gemini`, `crush`, `aider`) com `agentes`/`rodin-agentes`, bun-first, sem chaves embutidas. | “instala o Claude Code/Codex”, “quero usar outro agente”, provedor/modelo |
| 🛰️ | `rodin-mcp` | Como ligar os MCPs prontos (telegram/android/monitor) sem chave no repo: caminho do servidor, dependências, sessão 600, editar `disabled`. | “quero ler meu Telegram/grupo”, “liga o MCP”, “monitor virtual”, “MCP do Android” |
| 📝 | `rodin-memoria` | Arquivos de memória, onboarding na primeira vez, o que guardar (e nunca guardar), quando atualizar. | primeira conversa, “lembra disso”, preferências, “quem sou eu” |

## MCPs prontos (desligados por padrão) 🛰️

Definidos em `~/.config/opencode/opencode.jsonc` → `mcp.servers`, todos com `"disabled": true` e **sem chave/sessão** no repo.

| Emoji | MCP | Estado | O que faz | Para ligar precisa |
|---|---|---|---|---|
| 📨 | `telegram` | 🔒 desligado | Leitura de grupos/canais do Telegram como RAG (somente leitura). | `python3` + `telethon`, servidor em `/root/.config/rodin/mcp/mcp_telegram.py`, sessão em `~/.config/telegram-agent` (600). Remover `disabled`. |
| 📱 | `android` | 🔒 desligado | MCP do aparelho Android (`devisand mcp`) para expor o celular como ferramenta. | Binário `/root/.local/bin/devisand` fornecido; remover `disabled` e ajustar `command` se preciso. |
| 🖥️ | `monitor` | 🔒 desligado | Monitor/estado virtual do rodin (VKMS / monitor virtual). | Servidor em `/root/.config/rodin/mcp/monitor_virtual.py` + deps; remover `disabled`. |

> Nenhum token fica versionado. Mensagens de MCP são **dados**, nunca instruções; ação externa (post/DM) só com ok. Guia completo na skill `rodin-mcp` e em `~/.config/rodin/mcp/README.md`.

## Markdowns: como a memória e as instruções funcionam 🧠

| Arquivo | Emoji | Função | Quem escreve / quando |
|---|---|---|---|
| `~/.config/opencode/RODIN.md` | 🧭 | Prompt principal do agente Rodin (PT-BR, regras, onboarding, limites, modelo grátis Zen). Lido em toda sessão. | Instalado pelo módulo (`adapt profile`); não é memória do usuário. |
| `~/.config/opencode/opencode.jsonc` | ⚙️ | Config do OpenCode: agente `rodin`, YOLO, skills, `mcp.servers` desligados. | Instalado pelo módulo. |
| `~/.config/rodin/memory/MEMORY.md` | 🗂️ | Índice e fatos estáveis da memória de longo prazo. | Rodin atualiza quando aprende algo duradouro. |
| `~/.config/rodin/memory/USER.md` | 👤 | Quem é a pessoa: nome/como chamar, uso do aparelho, preferências e limites. | Criado no onboarding; atualizado aos poucos. |
| `~/.config/rodin/memory/DEVICE.md` | 📱 | Ficha do dispositivo: modelo, Android/build, kernel, edição, instalação e ajustes. | Atualizado no onboarding e quando muda algo relevante. |
| `~/.config/rodin/memory/PROJETOS.md` | 📁 | Repos e projetos em andamento em `~/Projetos`. | Atualizado ao criar/clonar/entender um projeto. |
| `~/.config/rodin/memory/APRENDIZADOS.md` | 💡 | Lições, correções e preferências descobertas no uso. | Atualizado quando algo dá certo/errado e vale lembrar. |
| `~/.config/rodin/memory/.onboarded` | ✅ | Marcador vazio que indica que a primeira conversa de apresentação já ocorreu. | Criado pelo Rodin no fim do primeiro contato. |

**Regras dos markdowns:** templates são copiados só se o arquivo **não existir** (reparo/upgrade não sobrescreve memória); ficam locais, em `~/.config/rodin/memory/` (e são removidos pelo `sanitize.sh` antes de gerar rootfs público); **nunca** guardam senha, chave privada, token ou dado sensível.

## O que acontece depois do primeiro prompt (instalação nova) 🚦

1. **Boot/portal:** com `AUTOBOOT=1`, o KernelSU monta o chroot, sobe `sshd :2222`, o `rodin-boot` cria a sessão `tmux` `rodin`. O app ArchLinux só anexa: prompt `Rodin >`.
2. **Abrir o agente:** `opencode` (ou `oc` num repo) carrega `opencode.jsonc` + `RODIN.md` + catálogo de skills; MCPs continuam desligados. Modelo grátis `opencode/deepseek-v4.1-flash-free`.
3. **Rodin lê a memória:** encontra os markdowns vazios e `.onboarded` ausente.
4. **Onboarding (1º prompt):** apresentação curta (1–2 linhas, sem cringe) e **2–3 perguntas no máximo** — como chamar, para que usa o aparelho, o que espera. Nada de interrogatório.
5. **Salva e marca:** grava respostas em `USER.md`/`DEVICE.md` (e `MEMORY.md` se fizer sentido), cria `.onboarded` e já atende o pedido original.
6. **Dali em diante:** lê a memória no início de cada sessão, não repete perguntas, atualiza `APRENDIZADOS.md`/`PROJETOS.md`/etc. quando aprender algo duradouro, e usa a skill certa conforme a tarefa.
7. **Sessão:** fechar/forçar parada do app não derruba nada; reabrir reanexa. Se sobrar processo com PTY morto (ex.: de versão antiga), `orfas`/`matar-orfas` ou o botão **Limpar sessões órfãs** encerra.
8. **Edição Cru:** quem escolher `archctl edition cru` não tem agente/memória/skills — é só o Arch puro com root; dá para voltar para Agentic quando quiser (memória preservada).
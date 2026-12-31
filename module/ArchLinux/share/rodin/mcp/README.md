# MCPs do Rodin

O `~/.config/opencode/opencode.jsonc` já traz três servidores **desligados** (`"disabled": true`),
sem nenhuma chave ou sessão:

| Nome | Comando esperado | Observação |
|---|---|---|
| `telegram` | `/usr/bin/python3 -B /root/.config/rodin/mcp/mcp_telegram.py` | leitura de grupos/canais; precisa de sessão Telethon (sem chave no repo) |
| `android` | `/root/.local/bin/devisand mcp` | MCP do aparelho Android (quando disponível) |
| `monitor` | `/usr/bin/python3 -B /root/.config/rodin/mcp/monitor_virtual.py` | monitor/estado virtual do rodin |

Para ligar: coloque o servidor no caminho esperado, instale as dependências (ex.: `python`,
`python-pip`, `python-telethon` no chroot) e remova `"disabled": true` da entrada em
`~/.config/opencode/opencode.jsonc`. Nunca coloque tokens/chaves no JSON versionado — use
variáveis de ambiente ou arquivos de sessão com permissão 600 fora do repo.

Veja a skill `rodin-mcp` para o passo a passo.
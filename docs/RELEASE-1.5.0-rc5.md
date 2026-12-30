# Rodin Linux 1.5.0 RC5 — universal, sem Termux

Candidata local na branch `feat/rodin-full`; `v1.4.1` continua estável.

## O que mudou

- Marca universal **Rodin**: hostname, prompt zsh `Rodin >`, agente OpenCode `rodin`, `RODIN.md`, assets e descrição do módulo. Removidas referências pessoais antigas do módulo, WebUI, testes e documentação.
- Migração automática no `adapt` e no reparo: instala `share/rodin`, remove perfis antigos do DevSan, limpa fontes antigas do `~/.zshrc` e atualiza `opencode.jsonc`.
- WebUI de instalação redesenhada: estado animado, anel de progresso, seis etapas, barra com brilho, log ao vivo, dicas acionáveis por erro, painel de diagnóstico copiável e respeito a `prefers-reduced-motion`.
- Terminal do KernelSU com texto simples, progressivo e em português; autoria somente no fim.
- Painel sem cards ou dependências de módulos externos.

## ZIPs (gerados de `module/ArchLinux`)

| Arquivo | Tamanho | SHA256 |
|---|---:|---|
| `out/ArchLinux-Lite-v1.5.0-rc5.zip` | 131022 | `7a9e6b181089857619f0ceeee795b4ec71c1faf17d08b20ff7b20e83dfd42f7a` |
| `out/ArchLinux-Full-v1.5.0-rc5.zip` | 990877672 | `fe0bc4cf4079460c5a1a468116768ea3ca2c83e1301c40fe92482046ba47ca68` |

## Validação

- `tests/test-*.sh`, `bun tests/test-webui.js`, `tests/archlinux-mounts.sh` (root) e `tests/check-full.sh` passaram. PowerShell só validado estaticamente (`pwsh` ausente).
- Atualização RC4 → RC5 no POCO X7 Pro: reboot, `arch-sshd` ativo, hostname `Rodin`, `.zshrc` com uma única fonte, `RODIN.md` e `opencode.jsonc` com `default_agent: rodin`. `opencode debug agents` listou o agente `rodin`.
- SSH interativo: prompt `Rodin >`, hostname `Rodin`, uid 0, `OpenCode Rodin Rs v2.5.1-rodin.4+5f1a3ac`.
- **Full RC5 offline do zero:** módulo anterior removido, reboot, `/data/arch` movido para backup `/data/rodin-backup-rc5-final/arch`, zero montagens do Arch, sem Termux, Wi-Fi e dados móveis desligados, sem rota IPv4/IPv6. `ksud module install` do ZIP Full, reboot, WebUI → **Instalar Arch**. Estados observados: `stage=extract` 65% com log ao vivo (“usando tarball local …/payload/rootfs.tar.gz”), `stage=adapt` 80%, `stage=done` 100%, `rc=0`. Resultado: 17/17 montagens, SSH 2222, SELinux Enforcing.
- Após a instalação, Wi-Fi religado e chave pública do PC adicionada: SSH e `arch-install status` OK. Nenhum APK necessário.

## Limitações e não validado

- App terminal próprio Rodin e autoinstalação do APK: **desenho proposto** em `docs/superpowers/specs/2026-12-30-rodin-terminal-design.md`; ainda não implementados.
- OrangeFox, ColorOS, BakaSU, kernels de 16 KiB e APK da Full como app: não testados nesta rodada.
- A Full ainda carrega o APK base histórico do Termux como payload opcional; o fluxo padrão não o instala.
- O log de instalação é o do `arch-install`; o terminal do gerenciador mostra apenas `ui_print` em texto.
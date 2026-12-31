---
name: Rodin · SSH (contatos e chaves)
description: Contatos SSH que o comando ssh aprende sozinho, código ~/.ssh/config.d/rodin-contatos, chaves em ~/.ssh e geração/registro de chaves. Use ao conectar por SSH, organizar hosts, chaves ou o ~/.ssh/config.
---

# Rodin · SSH (contatos e chaves)

O wrapper `ssh` salva automaticamente um contato quando uma conexão não falha (rc ≠ 255): resolve user/host/porta/chave com `ssh -G`, grava em `~/.config/rodin/ssh/contatos.tsv` e regenera `~/.ssh/config.d/rodin-contatos` (incluído por `Include` em `~/.ssh/config`). Não é histórico de comandos: é um catálogo de contatos.

## Comandos
- `ssh` (sem args) — menu fzf dos contatos e chaves.
- `ssh alvo` — conecta e aprende o contato se ainda não existir.
- `ssh-contato ls` — lista contatos (apelido, user@host, porta, chave, nota).
- `ssh-contato add <apelido> <user@host> [-p porta] [-i chave] [-n nota] [--fixo]` — adiciona/atualiza; `--fixo` grava em `fixos.tsv` (presets que não são sobrescritos pelo aprendizado).
- `ssh-contato renomear <antigo> <novo>`, `ssh-contato rm <apelido>`, `ssh-contato sync`.
- `ssh-contato importar` — lê os `Host` do `~/.ssh/config` (resolve via `ssh -G`) e cria contatos fixos em `fixos.tsv` (o menu `ssh` faz isso sozinho quando não há contatos).
- `ssh-chaves` / `chaves` — lista chaves privadas em `~/.ssh` com fingerprint, comentário e contatos que usam.
- `ssh-chave nova <nome> [comentario]` — `ssh-keygen` ed25519 (wrapper registra em `chaves.tsv` com nome/fingerprint).
- `ssh-chave copiar <nome>` — imprime a chave pública (`.pub`).

## Regras
- Nunca copie/leia/imprima chave privada; só `.pub`.
- Arquivos em `~/.config/rodin/ssh/` e `~/.ssh/config.d/` são 600/700.
- Chaves/passwords nunca vão para o repo nem para a memória do agente.

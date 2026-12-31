---
name: Rodin · Projetos (git/gh)
description: Uso de ~/Projetos, atalho projetos/pj, clone com gh, git local e organização de repos no chroot. Use ao trabalhar em código, clonar repo, revisar status/diff ou iniciar projeto novo.
---

# Rodin · Projetos (git/gh)

- Repos ficam em `~/Projetos`; `projetos`/`pj` lista (fzf) ou `projetos <nome>` entra direto.
- `gh auth login` (uma vez) e depois `gh repo clone <repo> ~/Projetos/<nome>`; o git do root usa `defaultBranch = main`.
- Atalhos git: `gs`, `gd`, `gds`, `gl`, `ga`, `gc`/`gcm`, `gp`, `gpf`, `gb`, `gco`, `gcb`, `gf`, `gpr`.
- Bun-first se `bun` existir (`b`, `br`, `bi`, `ba`, `bx`, `bt`); `pacman` para pacotes; `rg`/`fd`/`eza`/`bat` para buscar/ler.
- Commits pequenos e atômicos; mostre o diff/status real antes de afirmar.
- Push em repo alheio, force push e apagar repo remoto só com ok do usuário.
- OpenCode num repo: `oc <nome>` (ou `oc .`).

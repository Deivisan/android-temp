# Benchmarks — Chroot (ArchLinux 0.5) vs Termux normal vs Termux + proot

Objetivo: medir o custo real do método e publicar números honestos no post.

## Comparações
- **A — Chroot:** /data/arch via arch-enter (root, syscalls nativos, sem ptrace).
- **B — Termux normal:** prefixo /data/data/com.termux/files/usr (syscalls nativos, sandbox app).
- **C — Termux + proot:** mesmo rootfs Arch (ou proot-distro) com proot (ptrace em cada syscall).

## Tarefas (repetir 3×, pegar mediana)
1. **Fork/exec:** 1000 × true (custo de syscall).
2. **Startup shell:** 20 × zsh/sh -c true.
3. **CPU 1 core:** sha256sum de 256 MB; xz -6 de 32 MB; compressão zstd/gzip.
4. **CPU multi:** compressão com threads (-T4/-j8) e loop de cálculo em C.
5. **Compilação:** build de projeto C pequeno (gcc -O2, 200 arquivos gerados).
6. **Disco:** dd 512 MB fdatasync, leitura direta (iflag=direct), tar de 20k arquivos pequenos.
7. **Pacman/pip:** tempo de import de pacote Python / atualização simples.
8. **Jogo/emulador:** carregar .iso e correr N segundos (fps/ms por frame) no mesmo workload.
   - Precisa definir: PPSSPP (PSP .iso/.cso), AetherSX2 (PS2), Dolphin (GC/Wii) ou RetroArch.

## Observações
- /data é o mesmo sistema de arquivos para A/B/C; anotar I/O do termux em /data/data vs /data/arch.
- proot tem custo maior em fork/exec e E/S de arquivos (ptrace), que é o que mais dói em compilação/pacman/emulador.
- Guardar resultados em docs/BENCH-RESULTS.md com data, kernel, build e comandos.

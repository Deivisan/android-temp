# Binários vendorizados (Arch Linux ARM aarch64)

Os binários abaixo são copiados para o chroot em `/usr/bin` e `/usr/lib` pelo `adapt`
(`share/rodin/vendor/overlay`), para funcionar também na instalação offline (Full):

| Pacote | Versão | Origem | Licença |
|---|---|---|---|
| tmux | 3.8_b-1 | http://mirror.archlinuxarm.org/aarch64/extra/tmux-3.8_b-1-aarch64.pkg.tar.xz | BSD (LICENSE em `overlay/usr/share/licenses/tmux`) |
| fastfetch | 2.73.1-1 | http://mirror.archlinuxarm.org/aarch64/extra/fastfetch-2.73.1-1-aarch64.pkg.tar.xz | MIT |
| libutempter | 1.2.3-1 | http://mirror.archlinuxarm.org/aarch64/extra/libutempter-1.2.3-1-aarch64.pkg.tar.xz | LGPL-2.1-or-later |
| yyjson | 0.13.0-1 | http://mirror.archlinuxarm.org/aarch64/extra/yyjson-0.13.0-1-aarch64.pkg.tar.xz | MIT |

Dependências já presentes no rootfs: glibc, libevent, ncurses, libsystemd, libm, libgcc_s.
SHA256 dos pacotes usados na extração:

- tmux-3.8_b-1: `bbaacc97ecab5a0ff6dd4ab39dd86157e3296945810a65a10ea3cc4b72c1e1d7`
- fastfetch-2.73.1-1: `1777d1ee8758379403992adfffb5c0d757b93fb4f07ec726c795f7d339a4f7bf`
- libutempter-1.2.3-1: `021811f6324ce414f482fa2a7c8be094ae31efc4b421916e912560305320f985`
- yyjson-0.13.0-1: `ebc9d12952d14d65b76b0c410e599dc6fa671252e93f5bf6e303185d08194f84`

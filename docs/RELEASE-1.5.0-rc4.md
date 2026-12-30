# RC4 — console sem Termux · 29/12/2026

POCO X7 Pro, Infinity X Android 17, kernel 6.6.166-4k, KernelSU Next.
Candidata local; não altera a versão estável.

- Lite: instalação online limpa pela WebUI **na RC3**, seguida de atualização pelo ksud e reboot na RC4. Sem autorização de root do Termux e com o app parado, `uname -m` na WebUI → `aarch64` (460 ms); SSH por chave e `pc/verify.sh` passaram.
- Full RC4: removidos módulo e apps, reboot, confirmada ausência de mounts nos namespaces do init e do shell, árvore anterior movida para backup. Sem `/data/arch`, sem cache de rootfs no caminho de instalação e sem Termux/API/Styling. Wi-Fi e dados móveis desligados, rotas externas IPv4 e IPv6 indisponíveis. ZIP instalado por `ksud module install`, reboot, WebUI → Instalar Arch. `idle` → extração → reparo → `done`, 100%, rc=0, 17/17, SELinux Enforcing. `pc/verify.sh` passou ainda sem rede.
- Após restaurar Wi-Fi e adicionar a chave pública do PC: WebUI `id -u` → 0 (478 ms); SSH 2222 com chave do host conferida por USB → root, KAZUMA, aarch64, zsh, OpenCode Rodin Rs v2.5.1-rodin.4+5f1a3ac. Nenhum APK necessário.
- Testes locais: scripts test-*.sh, WebUI com Bun, mounts privilegiados e check-full. PowerShell só estático. Não testado em ColorOS, BakaSU ou recovery.

## Limites e próximos passos

`ui_print` usa texto simples; o gerenciador pode imprimir autoria antes de customize.sh. HTML fica na WebUI. O painel executa comandos, não mantém uma sessão PTY. Para substituir o Termux em sessões interativas: projetar cliente Android com autorização explícita, diagnóstico de primeiro uso, PTY, abas, divisões e renderização acelerada. Não conceder root automaticamente. Avaliar prompts em português e ferramentas Linux separadamente.

O APK opcional histórico usa targetSdk 28 e bibliotecas com alinhamento de 4 KiB. O Android exibiu avisos na instalação opcional da RC3; não os suprimimos no módulo. O caminho padrão da RC4 não solicita instalação. Full ainda carrega o APK opcional.

[OrangeFox Nader](https://github.com/nader295/OrangeFox-rodin/releases/tag/rodin-build-3-1) descreve perfis OS3/OS4; [NEESCHAL-3](https://github.com/NEESCHAL-3/OrangeFox-rodin-source/releases/tag/R12.0-rodin-20260907) separa HOS/AOSP. Perfis não provam acesso a dados criptografados em cada ROM. Nenhum recovery foi testado: ZIP para KernelSU no Android, não sideload de recovery. Para moonstone, preservar o chroot que atende SSH/Tailscale; somente consulta por rede realizada.

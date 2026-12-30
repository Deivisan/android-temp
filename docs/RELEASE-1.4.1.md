# Arch Linux ARM para rodin — v1.4.1

Instale **ArchLinux-module-v1.4.1.zip** pelo gerenciador KernelSU. Reinicie manualmente quando o gerenciador pedir. Abra a WebUI → **Instalar Arch**. A instalação requer internet, root e pelo menos 5 GB livres. O módulo não contém o rootfs: reutiliza os [955 MB da v1.4.0](https://github.com/Deivisan/android-temp/releases/tag/v1.4.0), com SHA256 fixado. Para atualizar uma instalação existente, use o ZIP novo e **Reparar**, não reextraia o Arch.

- #1: preserva gzip/zstd no envio local e no download. Git Bash pode baixar no PC; o módulo tenta o wget do BusyBox KSU se curl faltar, só com hash obrigatório.
- #2: preserva as categorias MLS do Termux, inclusive nos links; não torna o domínio untrusted_app_27 permissivo. Se o app ainda não tiver bootstrap, abra-o primeiro e volte à WebUI para configurar o wrapper.
- #3: module.prop e customize.sh na raiz. Baixe o artefato nomeado, não o ZIP do código-fonte.
- #4: verificação procura os executáveis dentro de /data/arch. Use `bash verify.sh --health` para a saúde de uma instalação existente; sem essa opção, também se exige stage=done.
- Segurança: recusa extração se permanecerem montagens; bloqueia purge, reaplicação de política em runtime e download oficial sem hash. Falhas de reparo, Termux e SSH não devem ser reportadas como sucesso.

Validação: suíte offline, teste de callback da WebUI e verificações de leitura no rodin. PowerShell apenas estático. A instalação limpa, a política SELinux nova após reboot e a interface no ColorOS ainda precisam de reteste. Não há diagnóstico conclusivo para cortes espontâneos.

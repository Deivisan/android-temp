# Arch Linux ARM Lite e Full 1.5.0 RC3 — POCO X7 Pro (rodin)

**Pré-release para testes.** Para uso diário, a [Lite v1.4.1](https://github.com/Deivisan/android-temp/releases/tag/v1.4.1) continua no canal estável. Full e Lite usam o mesmo ID `ArchLinux`: uma substitui a outra. Full não usa atualização automática. Guarde backup dos seus projetos.

- Lite online: `ArchLinux-Lite-v1.5.0-rc3.zip` (130.635 bytes), SHA256 `cbf22f9163b8150e5325e6eafd3872e8aa52ff38ff31baa5b78029d341121fd6`. Usa a rede, com atualização quando houver versão estável superior. ZIP e motor conferidos, sem instalação física desta variante RC3.
- Full offline: `ArchLinux-Full-v1.5.0-rc3.zip` (990.868.096 bytes).
- SHA256: `9093d6c4fe5619dda3dfaa9e048ec0b4a83962e48b1ed1d688b43bb5303055a1`.
- Full inclui rootfs gzip e Termux base arm64; não inclui API/Styling. Reserve espaço para o ZIP, a cópia extraída do módulo e pelo menos 5 GB livres para instalar o Arch.
- Sem `inetutils` no snapshot, Full fornece `hostname` somente para leitura de `/etc/hostname` sem argumentos. Se instalar `inetutils` depois, a ferramenta nativa tem preferência.

## Instalação

No Android, escolha o ZIP local em Módulos do KernelSU, reinicie e abra a WebUI. Em uma instalação nova use **Instalar Arch**. Para Arch existente, use **Reparar**. Não use `--force`. Para o Termux, execute a ação correspondente, abra o app para completar o bootstrap e repita a configuração se necessário. Não desinstale o Termux existente para trocar de assinatura.

Via USB com Android iniciado, ADB autorizado e root:

```sh
adb push ArchLinux-Full-v1.5.0-rc3.zip /data/local/tmp/ArchFull.zip
adb shell 'su -c "sha256sum /data/local/tmp/ArchFull.zip"'
# Só se o hash acima conferir:
adb shell 'su -c "/data/adb/ksud module install /data/local/tmp/ArchFull.zip"'
```

Reinicie manualmente depois do sucesso. Para voltar ao canal Lite, instale o ZIP da Lite pelo gerenciador e reinicie; não remova `/data/arch`. Downgrade direto não validado em todos os gerenciadores.

**Não use `adb sideload` nem flash no OrangeFox.** Este ZIP não contém instalador de recovery em `META-INF`. Transferir via ADB no Android e chamar `ksud` não equivale ao sideload de ROM. Um pacote para recovery exigiria validação independente de acesso a `/data` e compatibilidade com a instalação do KernelSU. Referências: [OrangeFox — criptografia](https://wiki.orangefox.tech/guides/encryption), [KernelSU — módulos](https://kernelsu.org/guide/module.html).

## Evidências e limites

Teste físico no rodin, Infinity X Android 17, kernel 6.6.166-4k, KernelSU Next 3.4.2: transferência USB, SHA256, `ksud module install`, hashes de ambos os payloads após reinício, 17/17 montagens sem propagação compartilhada, SELinux Enforcing, zsh root no chroot, SSH por chave na porta 2222 pela rede e `verify.sh --health` aprovado. O arquivo de chaves autorizadas manteve seu hash. A indicação `kernel_panic` também ocorreu após reboot solicitado; o pstore antigo não mudou. Não é diagnóstico dos desligamentos espontâneos.

Nas edições Full RC1 e RC3, em diretório descartável no mesmo aparelho, `unshare` com montagens privadas e sem rota de rede: extração e `adapt` reais, geração de chaves SSH, `hostname`, zsh e OpenCode presente. Nesse teste, reparo e inicialização do daemon foram substituídos por comandos sem efeito; os serviços reais foram verificados no boot com o Arch existente. Reparo pela WebUI testado na Lite 1.4.1 e Full RC1/RC2. Desde a RC2, o OpenBot opcional ausente não oferece mais a ação de ligar. Não validado: primeiro bootstrap do APK em Android sem Termux, fluxo completo da Full pela interface, BakaSU, ColorOS e OrangeFox. Não é uma certificação de estabilidade para todas as ROMs.

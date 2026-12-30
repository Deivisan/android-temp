#!/system/bin/sh
# KernelSU executa este arquivo depois da extração. A política entra apenas no boot.
edition=Lite
grep -qx 'OFFLINE=1' "$MODPATH/config.env" && edition=Full
ui_print "  ◆   Rodin Linux · $edition"
ui_print "      Arch Linux ARM no seu Android"
ui_print "[1/3] Conferindo o módulo e a WebUI"
for part in config.env bin/arch-install bin/adapt bin/arch-enter bin/archctl bin/arch-sshd webroot/index.html service.sh post-fs-data.sh; do
  [ -s "$MODPATH/$part" ] || abort "[E01] Ausente ou vazio: $part. Baixe o ZIP novamente."
done
ui_print "[2/3] Preparando os comandos do chroot e do SSH"
chmod 755 "$MODPATH/bin/"* "$MODPATH"/*.sh || abort "[E02] Não foi possível ativar os scripts do módulo."
if [ "$edition" = Full ]; then
  for part in payload/rootfs.tar.gz payload/termux.apk payload/archlinux.apk; do
    [ -s "$MODPATH/$part" ] || abort "[E03] Full incompleta: $part"
  done
  ui_print "[3/3] Arch e app ArchLinux incluídos. O app é instalado ao fim da instalação do Arch."
else
  ui_print "[3/3] Lite pronta. Use Wi-Fi para baixar o Arch (~955 MB)."
fi
ui_print "Pronto! Reinicie e abra a WebUI."
ui_print "Novo? Instalar Arch > Usar console. Já usa Arch? Reparar."
ui_print "Prompt Rodin > · agente OpenCode Rodin · app ArchLinux · SSH 2222."
ui_print "Zsh, Git, OpenSSH e OpenCode entram na etapa do Arch."
ui_print "Se algo falhar, abra Logs e copie o diagnóstico completo."
ui_print "Módulo por Deivison Santana"

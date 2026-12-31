#!/system/bin/sh
# KernelSU executa este arquivo depois da extração. A política entra apenas no boot.
edition=Lite
grep -qx 'OFFLINE=1' "$MODPATH/config.env" && edition=Full
ui_print "Rodin Linux · $edition"
for part in config.env bin/arch-install bin/adapt bin/arch-enter bin/archctl bin/arch-sshd bin/arch-update webroot/index.html service.sh post-fs-data.sh share/rodin/profile.zsh share/rodin/profile-agentic.zsh share/rodin/profile-cru.zsh share/rodin/sbin/rodin-boot share/rodin/bin/rodin-agentes share/rodin/vendor/overlay/usr/bin/tmux; do
  [ -s "$MODPATH/$part" ] || abort "[E01] Falta o arquivo $part. Baixe o ZIP novamente."
done
chmod 755 "$MODPATH/bin/"* "$MODPATH"/*.sh || abort "[E02] Não consegui ativar os comandos do módulo."
ui_print "• Módulo e WebUI verificados"
ui_print "• Comandos do Arch e SSH prontos"
if [ "$edition" = Full ]; then
  for part in payload/rootfs.tar.gz payload/termux.apk payload/archlinux.apk; do
    [ -s "$MODPATH/$part" ] || abort "[E03] Full incompleta: $part"
  done
  ui_print ""
  ui_print "Tudo incluído para instalar sem internet."
else
  ui_print ""
  ui_print "Conecte o Wi-Fi: o Arch será baixado (~955 MB)."
fi
ui_print "Reinicie e abra a WebUI → Instalar Arch."
ui_print "Autoboot + sessões tmux persistentes (portal); edição padrão: Agentic (troque para Cru na WebUI/archctl)."
ui_print "O app ArchLinux será instalado ao final."
ui_print "Deivison Santana"

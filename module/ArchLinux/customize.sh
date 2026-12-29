#!/system/bin/sh
# customize.sh — roda dentro do instalador do ksud (KernelSU Next / BakaSU) apos extrair o zip.
# O installer.sh extrai tudo 0644/0755 por diretorio e nao preserva o +x de bin/* e *.sh;
# sem isso o wrapper do Termux (/data/adb/arch-enter) morre com Permission denied.
# NAO pedimos hot install: a politica SELinux (sepolicy.rule) so deve ser carregada no boot.
ui_print "- Ajustando permissoes dos scripts"
chmod 755 "$MODPATH/bin/"* 2>/dev/null
chmod 755 "$MODPATH"/*.sh 2>/dev/null
true

#!/system/bin/sh
# uninstall — remove os ganchos do modulo e devolve o Termux ao shell padrao.
# O chroot em /data/arch NAO e tocado.
H=/data/data/com.termux/files/home

# 1. devolve o Termux: tira o nosso wrapper e restaura o shell anterior (backup) se existir.
if [ -f "$H/.termux/shell" ] && grep -q arch-enter "$H/.termux/shell" 2>/dev/null; then
  rm -f "$H/.termux/shell"
  if [ -e "$H/.termux/shell.bak" ] || [ -L "$H/.termux/shell.bak" ]; then
    mv -f "$H/.termux/shell.bak" "$H/.termux/shell" 2>/dev/null
  fi
fi

# 2. remove o link de compatibilidade
[ -L /data/adb/arch-enter ] && rm -f /data/adb/arch-enter

# 3. remove o script legado fora do modulo
rm -f /data/adb/service.d/arch-mounts.sh

exit 0

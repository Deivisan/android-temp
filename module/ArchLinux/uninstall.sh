#!/system/bin/sh
# uninstall — remove os ganchos do modulo e devolve o Termux ao shell padrao.
# O chroot em /data/arch NAO e tocado.
H=/data/data/com.termux/files/home
B=/data/data/com.termux/files/usr/bin

# 1. devolve o shell padrao do Termux
if [ -L "$H/.termux/shell" ] || [ -f "$H/.termux/shell" ]; then
  case "$(cat "$H/.termux/shell" 2>/dev/null)" in
    *arch-enter*|*ArchLinux*)
      rm -f "$H/.termux/shell"
      ln -s "$B/zsh" "$H/.termux/shell" 2>/dev/null
      chown -h 10369:10369 "$H/.termux/shell" 2>/dev/null
      ;;
  esac
fi

# 2. remove o link de compatibilidade
[ -L /data/adb/arch-enter ] && rm -f /data/adb/arch-enter

# 3. remove o script legado fora do modulo
rm -f /data/adb/service.d/arch-mounts.sh

exit 0

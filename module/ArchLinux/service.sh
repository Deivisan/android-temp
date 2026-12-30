#!/system/bin/sh
# service — late_start: repair no boot + auto-install da Full offline na primeira subida.
MODDIR=${0%/*}
LOG="$MODDIR/log"
mkdir -p "$LOG" 2>/dev/null

if [ -d /data/arch/usr ]; then
  {
    echo "=== service $(date '+%F %T') ==="
    sh "$MODDIR/bin/archctl" repair --boot || exit 1
    echo "=== fim $(date '+%F %T') ==="
  } >> "$LOG/boot.log" 2>&1
else
  echo "$(date '+%F %T') chroot ausente em /data/arch" >> "$LOG/boot.log"
  # Full offline: instala tudo sozinho na primeira subida depois do flash (sem abrir a WebUI).
  if [ "$(sed -n 's/^OFFLINE=//p' "$MODDIR/config.env" 2>/dev/null | head -1)" = 1 ] \
     && [ ! -f "$MODDIR/.autoinstall-tried" ] && [ -x "$MODDIR/bin/arch-install" ]; then
    : > "$MODDIR/.autoinstall-tried"
    echo "$(date '+%F %T') Full offline: auto-install iniciado" >> "$LOG/boot.log"
    nohup sh "$MODDIR/bin/arch-install" install </dev/null > "$LOG/install.log" 2>&1 &
  fi
fi

# sshd do chroot (porta 2222): sobe depois do boot completar, idempotente.
(
  i=0
  while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ $i -lt 120 ]; do
    i=$((i+1)); sleep 2
  done
  sleep 5
  [ -x "$MODDIR/bin/arch-sshd" ] && sh "$MODDIR/bin/arch-sshd" start
) >> "$LOG/boot.log" 2>&1 &

exit 0

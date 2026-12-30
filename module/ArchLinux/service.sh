#!/system/bin/sh
# service — late_start: aplica o repair completo e registra o resultado.
MODDIR=${0%/*}
LOG="$MODDIR/log"
mkdir -p "$LOG" 2>/dev/null

{
  echo "=== service $(date '+%F %T') ==="
  if [ ! -d /data/arch/usr ]; then
    echo "  [ aviso ] chroot ausente em /data/arch — instale pela WebUI"
    echo "=== fim ==="
    exit 0
  else
    sh "$MODDIR/bin/archctl" repair --boot || exit 1
  fi
  echo "=== fim $(date '+%F %T') ==="
} >> "$LOG/boot.log" 2>&1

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

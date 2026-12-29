#!/system/bin/sh
# post-fs-data — cedo no boot: prepara o chroot, reaplica a politica SELinux
# e garante que a WebUI continue carregavel (dono, permissoes e contexto).
MODDIR=${0%/*}
# auto-cura: ksud instalador extrai os scripts sem +x; garante exec dos binarios
chmod 755 "$MODDIR/bin/"* "$MODDIR"/*.sh 2>/dev/null
LOG="$MODDIR/log"
R=/data/arch
mkdir -p "$LOG" 2>/dev/null
T0=$(awk '{printf "%d", $1 * 1000}' /proc/uptime 2>/dev/null)

{
  echo "=== post-fs-data $(date '+%F %T') ==="

  if [ -d "$R/usr" ]; then
    mkdir -p "$R/dev" "$R/proc" "$R/sys" "$R/system" "$R/apex" "$R/linkerconfig" \
             "$R/vendor" "$R/odm" "$R/product" "$R/system_ext" "$R/mnt/vendor-ddk" \
             "$R/mnt/sdcard" "$R/mnt/data-android" "$R/tmp" "$R/run" "$R/dev/shm" 2>/dev/null
    chmod 1777 "$R/tmp" "$R/dev/shm" 2>/dev/null
    echo "  [ ok    ] diretorios do chroot"
  else
    echo "  [ aviso ] $R/usr ausente (chroot nao instalado)"
  fi

  KSUD=/data/adb/ksud
  [ -x "$KSUD" ] || KSUD=/data/adb/ksu/bin/ksud
  if [ -x "$KSUD" ]; then
    out=$("$KSUD" sepolicy apply "$MODDIR/sepolicy.rule" 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ]; then
      echo "  [ ok    ] politica SELinux aplicada (permissive untrusted_app_27)"
    else
      echo "  [ FALHA ] ksud sepolicy apply rc=$rc"
      printf '%s\n' "$out" | tail -3 | sed 's/^/            /'
    fi
  else
    echo "  [ aviso ] ksud ausente; politica sera aplicada pelo gerenciador"
  fi

  # WebUI: o WebView do KernelSU le webroot via root; arquivos precisam de
  # dono 0:0, 755/644 e contexto system_file. O installer faz isso, mas se o
  # modulo for atualizado por fora (adb push) o contexto vira adb_data_file e
  # a pagina abre EM BRANCO. Auto-cura a cada boot.
  W="$MODDIR/webroot"
  if [ -d "$W" ]; then
    chown -R 0:0 "$W" 2>/dev/null
    find "$W" -type d -exec chmod 755 {} + 2>/dev/null
    find "$W" -type f -exec chmod 644 {} + 2>/dev/null
    chcon -R u:object_r:system_file:s0 "$W" 2>/dev/null
    echo "  [ ok    ] webroot (0:0, 755/644, system_file)"
  else
    echo "  [ aviso ] webroot ausente (sem interface)"
  fi

  T1=$(awk '{printf "%d", $1 * 1000}' /proc/uptime 2>/dev/null)
  echo "  ($((T1 - T0)) ms)"
  echo "=== fim ==="
} >> "$LOG/boot.log" 2>&1

exit 0

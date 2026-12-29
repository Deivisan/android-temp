#!/system/bin/sh
# action — botao "Acao" no KernelSU: diagnostico + reparo + teste, verboso.
MODDIR=${0%/*}
CTL="$MODDIR/bin/archctl"

echo "ArchLinux · $(sed -n 's/^version=//p' "$MODDIR/module.prop" 2>/dev/null)"
echo "modulo : $MODDIR"
echo "data   : $(date '+%F %T')"
echo "----------------------------------------"
sh "$CTL" doctor
echo
echo "----------------------------------------"
sh "$CTL" repair
echo
sh "$CTL" test

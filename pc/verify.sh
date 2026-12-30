#!/usr/bin/env bash
# verify.sh — criterios de aceite do Arch/Kazuma no rodin via adb (exit 0 = tudo verde)
# uso: verify.sh [--serial SERIAL] [--health] [--with-termux]
set -euo pipefail
SERIAL=""; HEALTH=0; WITH_TERMUX=0
while [ $# -gt 0 ]; do
  case "$1" in
    --with-termux) WITH_TERMUX=1; shift ;;
    --health) HEALTH=1; shift ;;
    --serial) SERIAL=${2:-}; shift 2 ;;
    -h|--help) echo "uso: verify.sh [--serial SERIAL] [--health] [--with-termux]"; exit 0 ;;
    *) echo "verify: opcao desconhecida: $1" >&2; exit 2 ;;
  esac
done
command -v adb >/dev/null 2>&1 || { echo "verify: adb nao encontrado no PATH" >&2; exit 2; }
if [ -n "$SERIAL" ]; then ADB=(adb -s "$SERIAL"); else
  S=$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')
  [ -n "$S" ] || { echo "verify: nenhum aparelho em estado device no adb" >&2; exit 2; }
  ADB=(adb -s "$S"); SERIAL=$S
fi
echo "verify: aparelho $SERIAL"
FAIL=0
ok()   { echo "  [ ok   ] $*"; }
fail() { echo "  [ FALHA] $*"; FAIL=$((FAIL+1)); }
# roda comando como root no aparelho
sh_su() { "${ADB[@]}" shell "su -c '$1'" 2>&1 | tr -d '\r'; }

out=$(sh_su 'id' || true)
case "$out" in *uid=0*) ok "su root (uid=0)";; *) fail "su root: saiu '$out'";; esac

out=$(sh_su 'sh /data/adb/modules/ArchLinux/bin/archctl doctor' || true)
printf '%s' "$out" | grep -q 'falhas=0' && ok "archctl doctor: falhas=0" || fail "archctl doctor nao deu falhas=0"
printf '%s' "$out" | grep -q 'tudo certo' && ok "veredito: tudo certo" || fail "veredito do doctor nao foi 'tudo certo'"

out=$(sh_su '/data/adb/arch-enter -c "id"' || true)
case "$out" in *uid=0*) ok "arch-enter: uid=0 dentro do chroot";; *) fail "arch-enter: saiu '$out'";; esac

out=$(sh_su '/data/adb/arch-enter -c "hostname"' || true)
case "$out" in *KAZUMA*) ok "hostname KAZUMA no chroot";; *) fail "hostname no chroot: '$out'";; esac

if [ "$HEALTH" = 1 ]; then
  echo "  [ info ] saude atual; historico do instalador nao avaliado"
else
  out=$(sh_su 'cat /data/local/tmp/arch-install.status' || true)
  printf '%s\n' "$out" | grep -qx 'stage=done' && ok "status stage=done" || fail "status sem stage=done"
  printf '%s\n' "$out" | grep -qx 'rc=0' && ok "status rc=0" || fail "status sem rc=0"
fi

out=$(sh_su 'test -x /data/arch/usr/bin/zsh && test -x /data/arch/root/.local/bin/OpenCode-Rodin && test -e /data/arch/root/.local/bin/opencode && echo sim' || true)
case "$out" in *sim*) ok "zsh e OpenCode-Rodin/opencode no chroot";; *) fail "zsh/OpenCode ausentes no chroot";; esac

if [ "$WITH_TERMUX" = 1 ]; then
  out=$(sh_su 'S=/data/data/com.termux/files/home/.termux/shell; if [ -f $S ] && [ ! -L $S ] && [ "$(stat -c %a $S)" = 2755 ] && grep -q arch-enter $S && [ -f /data/data/com.termux/files/home/.hushlogin ]; then echo sim; else echo nao; fi' || true)
  case "$out" in *sim*) ok "wrapper do Termux (arquivo 2755 + arch-enter + hushlogin)";; *) fail "wrapper do Termux incompleto: '$out'";; esac
fi

out=$(sh_su 'sh /data/adb/modules/ArchLinux/bin/arch-sshd status' || true)
if grep -q '^arch-sshd: RODANDO ' <<< "$out" && grep -qx 'porta 2222: ESCUTANDO' <<< "$out"; then
  ok "sshd: processo ativo e porta 2222 escutando"
else
  fail "sshd sem listener confirmado: $out"
fi

out=$(sh_su 'getenforce' || true)
echo "  [ info ] SELinux: $out"

echo
if [ "$FAIL" = 0 ]; then echo "verify: PASS (tudo verde)"; exit 0; else echo "verify: FALHOU ($FAIL falha(s))"; exit 1; fi

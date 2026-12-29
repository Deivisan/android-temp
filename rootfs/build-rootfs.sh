#!/system/bin/sh
# build-rootfs.sh — gera o rootfs adaptado (sanitizado) a partir do chroot instalado
# Roda no rodin: adb push rootfs/*.sh /data/local/tmp/ && adb shell "su -c 'sh /data/local/tmp/build-rootfs.sh'"
# Saida: /data/local/tmp/rootfs-archlinuxarm-rodin-YYYYMMDD.tar.gz (+ .sha256)
# (gzip: o zstd CLI do rodin 6.6.166-4k responde "error 11 Unsupported parameter")
#
# Env: ARCH_ROOT (/data/arch), ROOTFS_OUT (/data/local/tmp), ROOTFS_STAMP (YYYYMMDD)
R=${ARCH_ROOT:-/data/arch}
OUTDIR=${ROOTFS_OUT:-/data/local/tmp}
STAMP=${ROOTFS_STAMP:-$(date +%Y%m%d)}
OUT="$OUTDIR/rootfs-archlinuxarm-rodin-$STAMP.tar.gz"
HERE=$(cd "$(dirname "$0")" && pwd)

[ -d "$R/usr" ] || { echo "build-rootfs: chroot ausente em $R" >&2; exit 1; }
[ -f "$HERE/sanitize.sh" ] || { echo "build-rootfs: sanitize.sh ausente em $HERE" >&2; exit 1; }

# 1) para sshd e qualquer processo do chroot (gpg-agent etc.)
if [ -f "$R/run/sshd.pid" ]; then
  _pid=$(cat "$R/run/sshd.pid" 2>/dev/null)
  [ -n "$_pid" ] && kill "$_pid" 2>/dev/null
fi
for _p in $(ls -ld /proc/[0-9]*/root 2>/dev/null | grep " -> $R" | sed -n 's|.*/proc/\([0-9]*\)/root.*|\1|p'); do
  kill "$_p" 2>/dev/null
done
sleep 1

# 2) desmonta tudo que estiver sob $R (repete ate nao sobrar nada) para o tar nao atravessar mounts
_i=0
while [ "$_i" -lt 12 ]; do
  _m=$(awk -v r="$R" '$2 == r || index($2, r "/") == 1 {print $2}' /proc/mounts 2>/dev/null | awk '{a[NR]=$0} END{for(i=NR;i>=1;i--) print a[i]}')
  [ -n "$_m" ] || break
  printf '%s\n' "$_m" | while IFS= read -r mp; do [ -n "$mp" ] && umount -l "$mp" 2>/dev/null; done
  _i=$((_i + 1)); sleep 1
done
_left=$(awk -v r="$R" '$2 == r || index($2, r "/") == 1 {print $2}' /proc/mounts 2>/dev/null | wc -l | tr -d ' ')
if [ "$_left" != 0 ]; then
  echo "build-rootfs: ainda ha $_left montagem(ns) sob $R depois de tentar desmontar; rode 'archctl repair' e tente de novo" >&2
  awk -v r="$R" '$2 == r || index($2, r "/") == 1 {print "  " $2}' /proc/mounts >&2
  exit 1
fi

# 3) sanitiza (segredos/caches/historicos fora)
ARCH_ROOT="$R" sh "$HERE/sanitize.sh" || { echo "build-rootfs: sanitize falhou" >&2; exit 1; }

# 4) tar zstd com owners numericos/preservados
rm -f "$OUT" "$OUT.sha256"
if ! tar -czpf "$OUT" --numeric-owner -C "$R" .; then
  echo "build-rootfs: tar falhou" >&2
  rm -f "$OUT"
  exit 1
fi

# 5) sha256 + tamanho
( cd "$OUTDIR" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" ) || { echo "build-rootfs: sha256 falhou" >&2; exit 1; }
_sz=$(stat -c %s "$OUT" 2>/dev/null)
_sha=$(awk '{print $1}' "$OUT.sha256")
echo "OUT=$OUT"
echo "SIZE=$_sz"
echo "SHA256=$_sha"
if [ -n "$_sz" ] && [ "$(( $_sz / 1048576 ))" -ge 2048 ]; then
  echo "build-rootfs: AVISO: arquivo >= 2 GB (limite de asset do GitHub)" >&2
  exit 2
fi
exit 0
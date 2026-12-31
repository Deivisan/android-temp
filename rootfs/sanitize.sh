#!/system/bin/sh
# sanitize.sh — limpa segredos/caches/historicos de um chroot antes de gerar o rootfs publico
# Env: ARCH_ROOT (default /data/arch)
# Preserva o sistema (passwd, pacotes, bin/OpenCode-Rodin); remove so o que e secreto/lixo.
R=${ARCH_ROOT:-/data/arch}
[ -d "$R" ] || { echo "sanitize: $R nao existe" >&2; exit 1; }

# chaves de host ssh (sao geradas no aparelho no install)
rm -f "$R"/etc/ssh/ssh_host_* 2>/dev/null

# authorized_keys / known_hosts / chaves privadas de root e das homes (mantem o diretorio .ssh)
for d in "$R/root/.ssh" "$R"/home/*/.ssh; do
  [ -d "$d" ] || continue
  rm -f "$d"/authorized_keys "$d"/authorized_keys2 "$d"/known_hosts "$d"/known_hosts.old 2>/dev/null
  rm -f "$d"/id_* "$d"/*.pem "$d"/*.key "$d"/config "$d"/config.d/* 2>/dev/null
done

# perfil/memoria/contatos ssh do Rodin (o adapt reinstala o perfil limpo na instalacao)
rm -rf "$R"/root/.config/rodin "$R"/home/*/.config/rodin 2>/dev/null

# historicos das shells (inclusive o historico do perfil Rodin)
rm -f "$R"/root/.*history "$R"/root/.zsh_history_rodin "$R"/home/*/.*history "$R"/home/*/.zsh_history_rodin 2>/dev/null

# config/credenciais/dados do opencode nas homes (mantem ~/.local/bin/OpenCode-Rodin e o symlink)
rm -rf "$R"/home/*/.local/share/opencode "$R"/home/*/.local/state/opencode "$R"/home/*/.config/opencode "$R"/home/*/.cache/opencode 2>/dev/null
rm -rf "$R"/root/.local/share/opencode "$R"/root/.local/state/opencode "$R"/root/.config/opencode "$R"/root/.cache/opencode 2>/dev/null

# perfis antigos (devsan/kazuma) e zshrc legado — o adapt instala o perfil Rodin
rm -rf "$R"/root/.config/devsan "$R"/home/*/.config/devsan 2>/dev/null
for _z in "$R"/root/.zshrc "$R"/home/*/.zshrc; do
  [ -f "$_z" ] && grep -qE 'devsan|KAZUMA|kazuma' "$_z" 2>/dev/null && rm -f "$_z" 2>/dev/null
done

# cache do pacman
rm -rf "$R"/var/cache/pacman/pkg/* 2>/dev/null

# logs (trunca arquivos)
if [ -d "$R/var/log" ]; then
  find "$R/var/log" -type f 2>/dev/null | while IFS= read -r f; do : > "$f" 2>/dev/null; done
fi

# sockets (ex.: S.gpg-agent) — o toybox tar falha com tipo 140000
find "$R" -type s -exec rm -f {} + 2>/dev/null

# temporarios (inclusive ocultos)
for t in "$R/tmp" "$R/var/tmp" "$R/run"; do
  [ -d "$t" ] || continue
  rm -rf "$t"/* "$t"/.[!.]* "$t"/..?* 2>/dev/null
done

exit 0
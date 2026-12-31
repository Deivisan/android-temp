# Rodin · edição Agentic — Arch Linux ARM no chroot (root), IA pessoal do dispositivo
[[ -o interactive ]] || return 0

# ── Ambiente ────────────────────────────────────────────────────────────────
typeset -U path
path=("$HOME/.local/bin" "$HOME/.bun/bin" /usr/local/sbin /usr/local/bin $path)
export PATH
if [[ -d "$HOME/.bun/bin" ]]; then
  export BUN_INSTALL="$HOME/.bun"
fi
export LANG="${LANG:-C.UTF-8}"

# ── Prompt ──────────────────────────────────────────────────────────────────
unsetopt prompt_subst
setopt prompt_percent no_beep
typeset -g _rd_locale="${LC_ALL:-${LC_CTYPE:-${LANG:-C}}}"
if [[ ${RODIN_ASCII:-0} == 1 || ${TERM:-dumb} == dumb || ${_rd_locale:l} != (*utf-8*|*utf8*) ]]; then
  PROMPT='Rodin > '
else
  PROMPT='%F{cyan}Rodin%f %F{green}>%f '
fi
RPROMPT=''
unset _rd_locale

# ── Histórico (ligado por padrão; RODIN_HISTORY=0 desliga) ──────────────────
if [[ ${RODIN_HISTORY:-1} != 0 ]]; then
  typeset -g _rd_hist="$HOME/.zsh_history_rodin"
  if [[ ! -L $_rd_hist && ! -e $_rd_hist ]]; then
    ( umask 077; setopt noclobber; : > "$_rd_hist" ) 2>/dev/null
  fi
  if [[ -f $_rd_hist && ! -L $_rd_hist && -O $_rd_hist ]] \
    && [[ "$(command stat -c '%a' -- "$_rd_hist" 2>/dev/null)" == 600 ]]; then
    HISTFILE="$_rd_hist"
    HISTSIZE=5000
    SAVEHIST=5000
    setopt hist_ignore_space hist_ignore_all_dups hist_save_no_dups share_history
  fi
  unset _rd_hist
else
  unset HISTFILE
  HISTSIZE=0
  SAVEHIST=0
  unsetopt share_history inc_append_history inc_append_history_time append_history
fi

# ── Aliases de ferramentas (só quando instaladas) ───────────────────────────
if (( $+commands[eza] )); then
  alias ls='eza --icons=auto'
  alias ll='eza -la --icons=auto --git'
  alias la='eza -a --icons=auto'
  alias lt='eza --tree --level=2 --icons=auto'
else
  alias ll='ls -lah'
  alias la='ls -a'
fi
(( $+commands[bat] )) && alias c='bat --plain --paging=never'
(( $+commands[fd] )) && alias ff='fd'
(( $+commands[rg] )) && alias s='rg'
(( $+commands[zoxide] )) && eval "$(zoxide init zsh 2>/dev/null)"
if (( $+commands[git] )); then
  alias g='git' gs='git status' gd='git diff' gds='git diff --staged'
  alias gl='git log --oneline --graph --all' ga='git add' gaa='git add -A'
  alias gc='git commit' gcm='git commit -m' gp='git push'
  alias gpf='git push --force-with-lease' gb='git branch' gco='git checkout'
  alias gcb='git checkout -b' gf='git fetch --all' gpr='git pull --rebase'
fi
if (( $+commands[bun] )); then
  alias b='bun' br='bun run' bi='bun install' ba='bun add' bx='bunx' bt='bun test'
fi
alias reload='source ~/.zshrc'
alias rezsh='exec zsh'
alias zshconfig='bat --plain --paging=never ~/.zshrc 2>/dev/null || cat ~/.zshrc'
alias rodin-prompt='bat --plain --paging=never ~/.config/opencode/RODIN.md 2>/dev/null || cat ~/.config/opencode/RODIN.md'

# ── Device info ─────────────────────────────────────────────────────────────
_rd_prop() {
  local p=$1 v
  if (( $+commands[getprop] )); then
    v=$(getprop "$p" 2>/dev/null)
    [[ -n $v ]] && { print -r -- "$v"; return 0; }
  fi
  local f
  for f in /system/build.prop /vendor/build.prop /odm/etc/build.prop /product/build.prop /system_ext/build.prop; do
    [[ -r $f ]] || continue
    v=$(command sed -n "s/^${p}=//p" "$f" 2>/dev/null | head -1)
    [[ -n $v ]] && { print -r -- "$v"; return 0; }
  done
  return 1
}

_rd_fmt_uptime() {
  local up=${1%%.*} d h m
  (( d = up / 86400, h = (up % 86400) / 3600, m = (up % 3600) / 60 ))
  (( d > 0 )) && print -nr -- "${d}d "
  print -nr -- "${h}h ${m}min"
}

status() {
  emulate -L zsh
  local model release sdk build kernel soc bat bst btemp
  local mem_t mem_a swap_t swap_f up up_s ed pkgs sess sshd
  model=$(_rd_prop ro.product.model); [[ -n $model ]] || model=$(_rd_prop ro.product.device)
  release=$(_rd_prop ro.build.version.release)
  sdk=$(_rd_prop ro.build.version.sdk)
  build=$(_rd_prop ro.build.display.id)
  kernel=$(uname -r)
  soc=$(_rd_prop ro.soc.model); [[ -n $soc ]] || soc=$(_rd_prop ro.board.platform)
  bat=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null)
  bst=$(cat /sys/class/power_supply/battery/status 2>/dev/null)
  btemp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null)
  if [[ -n $btemp && $btemp == <-> ]]; then
    (( btemp > 1000 )) && btemp=$(( btemp / 1000 )) || btemp=$(( btemp / 10 ))
  fi
  read -r mem_t mem_a _ < <(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print t, a}' /proc/meminfo 2>/dev/null)
  read -r swap_t swap_f _ < <(awk '/^SwapTotal:/{t=$2} /^SwapFree:/{f=$2} END{print t, f}' /proc/meminfo 2>/dev/null)
  read -r up _ < /proc/uptime 2>/dev/null
  up_s=$(_rd_fmt_uptime "${up:-0}")
  ed=$(cat "$HOME/.config/rodin/edition" 2>/dev/null); ed=${ed:-agentic}
  pkgs=$(command pacman -Q 2>/dev/null | wc -l | tr -d ' ')
  sess=$(command tmux ls 2>/dev/null | wc -l | tr -d ' ')
  if command ss -ltn 2>/dev/null | grep -q ':2222 '; then sshd='ativo :2222'; else sshd='parado'; fi

  local d1 d2 memswap batline
  batline="${bat:-?}%"
  [[ -n $bst ]] && batline+=" ($bst)"
  [[ -n $btemp ]] && batline+=" · ${btemp}°C"
  memswap="?"
  if [[ -n $mem_t && -n $mem_a ]]; then
    memswap="$(( (mem_t - mem_a) / 1024 )) MB usados / $(( mem_t / 1024 )) MB"
    if [[ -n $swap_t && $swap_t != 0 ]]; then
      memswap+=" · swap $(( (swap_t - ${swap_f:-0}) / 1024 ))/$(( swap_t / 1024 )) MB"
    fi
  fi
  d1=$(command df -h / 2>/dev/null | awk 'NR==2{print $3"/"$2" ("$5")"}')
  d2=$(command df -h /mnt/sdcard 2>/dev/null | awk 'NR==2{print $3"/"$2" ("$5")"}')
  print -P "%F{cyan}◆ Rodin%f · ${model:-Android} · Android ${release:-?} (SDK ${sdk:-?})"
  print -r -- "  build    : ${build:-?}"
  print -r -- "  kernel   : $kernel · ${soc:-?}"
  print -r -- "  bateria  : $batline"
  print -r -- "  memória  : $memswap"
  print -r -- "  uptime   : $up_s"
  print -r -- "  rede     : $(command ip -4 -o addr show scope global 2>/dev/null | awk '{print $2": "$4}' | paste -sd' ' -)"
  print -r -- "  arch     : $(sed -n 's/^PRETTY_NAME="\(.*\)"/\1/p' /etc/os-release 2>/dev/null | head -1) · edição $ed · $pkgs pacotes"
  print -r -- "  disco    : ${d1:-?}${d2:+ · sdcard $d2}"
  print -r -- "  sessões  : ${sess:-0} tmux · sshd $sshd"
}

# ── fetch: Arch em pirâmide ────────────────────────────────────────────────
rodin-fetch() {
  emulate -L zsh
  if (( $+commands[fastfetch] )) && command fastfetch --logo arch "$@" 2>/dev/null; then
    return
  fi
  local -a logo
  logo=(
    '                   -`'
    '                  .o+`'
    '                 `ooo/'
    '                `+oooo:'
    '               `+oooooo:'
    '               -+oooooo+:'
    '             `/:-:++oooo+:'
    '            `/++++/+++++++:'
    '           `/++++++++++++++:'
    '          `/+++ooooooooooooo/`'
    '         ./ooosssso++osssssso+`'
    '        .oossssso-````/ossssss+`'
    '       -osssssso.      :ssssssso.'
    '      :osssssss/        osssso+++.'
    '     /ossssssss/        +ssssooo/-'
    '   `/ossssso+/:-        -:/+osssso+-'
    '  `+sso+:-`                 `.-/+oso:'
    ' `++:.                           `-/+'
    ' .`                                 `/'
  )
  local line
  print -P '%F{cyan}Rodin%f %F{blue}Arch Linux ARM%f · %F{green}%n@%m%f'
  for line in "${logo[@]}"; do print -P "%F{blue}${line}%f"; done
  print -r -- ""
  print -r -- "  OS      : $(sed -n 's/^PRETTY_NAME="\(.*\)"/\1/p' /etc/os-release 2>/dev/null | head -1)"
  print -r -- "  Kernel  : $(uname -r) ($(uname -m))"
  print -r -- "  Uptime  : $(_rd_fmt_uptime "$(cut -d. -f1 /proc/uptime 2>/dev/null)")"
  print -r -- "  Shell   : zsh $ZSH_VERSION"
  print -r -- "  Editor  : ${EDITOR:-nano}"
  print -r -- "  CPU     : $(_rd_prop ro.soc.model 2>/dev/null || echo "$(uname -m)")"
  print -r -- "  Memória : $(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{if(t)printf "%d MB / %d MB", (t-a)/1024, t/1024}' /proc/meminfo 2>/dev/null)"
  print -r -- "  Bateria : $(cat /sys/class/power_supply/battery/capacity 2>/dev/null)%"
  print -r -- "  Sessões : $(command tmux ls 2>/dev/null | wc -l | tr -d ' ') tmux"
}
alias fetch='rodin-fetch'
alias neofetch='rodin-fetch' 2>/dev/null

# ── projetos ────────────────────────────────────────────────────────────────
projetos() {
  emulate -L zsh
  local root="$HOME/Projetos" d sel target
  local -a repos
  [[ -d $root ]] || { print -u2 -r -- "projetos: $root não existe"; return 1; }
  for d in "$root"/*(N/); do
    [[ -d "$d/.git" || -f "$d/.git" ]] && repos+=("${d:A}")
  done
  if (( $# > 0 )); then
    target="$root/$1"
    if [[ -d $target ]]; then builtin cd -- "$target"; return; fi
    for d in "${repos[@]}"; do
      [[ ${d:t:l} == *"${1:l}"* ]] && { builtin cd -- "$d"; return; }
    done
    print -u2 -r -- "projetos: não achei '$1'"; return 1
  fi
  if (( ${#repos} == 0 )); then
    builtin cd -- "$root"
    print -r -- 'Nenhum repo em ~/Projetos ainda. Depois de "gh auth login": gh repo clone <repo> ~/Projetos/<nome>'
    return 0
  fi
  if (( $+commands[fzf] )) && [[ -t 0 && -t 1 ]]; then
    sel=$(print -rl -- "${repos[@]}" | command fzf --prompt='Rodin › projetos > ' --no-multi) || { builtin cd -- "$root"; return 0; }
    [[ -n $sel ]] && builtin cd -- "$sel"
  else
    builtin cd -- "$root"
    print -rl -- "${repos[@]}"
  fi
}
alias pj='projetos'

# ── oc — abre o OpenCode (binário ou repo em ~/Projetos) ───────────────────
oc() {
  emulate -L zsh
  local bin dir m
  bin=$(whence -p opencode 2>/dev/null) || { print -u2 -r -- 'oc: opencode não encontrado no PATH'; return 127 }
  if (( $# > 0 )) && [[ $1 != -* && $1 != */* && ! -e $1 ]]; then
    dir="$HOME/Projetos/$1"
    if [[ ! -d $dir ]]; then
      m=$(command ls -d "$HOME/Projetos"/*(N/) 2>/dev/null | while IFS= read -r x; do [[ ${x:t:l} == *"${1:l}"* ]] && print -r -- "$x"; done | head -1)
      [[ -n $m ]] && dir=$m
    fi
    if [[ -d $dir ]]; then shift; builtin cd -- "$dir" || return 1; fi
  fi
  command "$bin" "$@"
}
alias OC='oc' Oc='oc' oc-here='oc .' ocv='oc --version'

# ── SSH: contatos + chaves ──────────────────────────────────────────────────
_rodin_ssh_dir() { print -r -- "$HOME/.config/rodin/ssh"; }
_rodin_ssh_contatos() { print -r -- "$(_rodin_ssh_dir)/contatos.tsv"; }
_rodin_ssh_fixos() { print -r -- "$(_rodin_ssh_dir)/fixos.tsv"; }
_rodin_ssh_chaves_db() { print -r -- "$(_rodin_ssh_dir)/chaves.tsv"; }

_rodin_ssh_init() {
  local d cfg
  d=$(_rodin_ssh_dir)
  mkdir -p "$d" "$HOME/.ssh/config.d" 2>/dev/null
  chmod 700 "$d" "$HOME/.ssh" "$HOME/.ssh/config.d" 2>/dev/null
  [[ -f "$d/contatos.tsv" ]] || ( umask 077; print -r -- '# apelido|usuario|host|porta|chave|nota' > "$d/contatos.tsv" )
  [[ -f "$d/fixos.tsv" ]] || : > "$d/fixos.tsv"
  [[ -f "$d/chaves.tsv" ]] || ( umask 077; print -r -- '# nome|caminho|fingerprint|comentario' > "$d/chaves.tsv" )
  cfg="$HOME/.ssh/config"
  if [[ ! -f "$cfg" ]]; then
    ( umask 077; print -r -- 'Include config.d/rodin-contatos' > "$cfg" )
  elif ! grep -q 'config.d/rodin-contatos' "$cfg" 2>/dev/null; then
    local tmp="$cfg.rodin.$$"
    { print -r -- 'Include config.d/rodin-contatos'; cat "$cfg"; } > "$tmp" && mv -f "$tmp" "$cfg"
  fi
}

_rodin_ssh_all_rows() {
  local f src
  for f in "$(_rodin_ssh_contatos)" "$(_rodin_ssh_fixos)"; do
    [[ -r $f ]] || continue
    src=${${f:t}%.tsv}
    command awk -F'|' -v src="$src" '!/^#/ && NF>=2 && $1!="" {printf "%s|%s|%s|%s|%s|%s|%s\n", src,$1,$2,$3,$4,$5,$6}' "$f"
  done
}

_rodin_ssh_add_row() { # arquivo alias user host port key nota
  local file=$1 alias=$2 user=$3 host=$4 port=$5 key=$6 nota=$7
  _rodin_ssh_init
  file=$(_rodin_ssh_dir)/"${file%.tsv}.tsv"
  [[ -f $file ]] || ( umask 077; print -r -- '# apelido|usuario|host|porta|chave|nota' > "$file" )
  local tmp="$file.$$"
  command awk -F'|' -v a="$alias" '!/^#/ && $1==a {next} {print}' "$file" > "$tmp" 2>/dev/null || { rm -f "$tmp"; return 1; }
  [[ -s $tmp ]] || print -r -- '# apelido|usuario|host|porta|chave|nota' > "$tmp"
  print -r -- "${alias}|${user}|${host}|${port}|${key}|${nota}" >> "$tmp"
  chmod 600 "$tmp" 2>/dev/null
  mv -f "$tmp" "$file"
}

_rodin_ssh_sync() {
  _rodin_ssh_init
  local out="$HOME/.ssh/config.d/rodin-contatos" tmp="$out.$$"
  local src alias user host port key nota
  {
    print -r -- '# gerado pelo Rodin (ssh-contato) — não edite à mão; edite contatos.tsv/fixos.tsv'
    _rodin_ssh_all_rows | while IFS='|' read -r src alias user host port key nota; do
      [[ -n $alias && -n $host ]] || continue
      print -r -- "Host $alias"
      [[ -n $user ]] && print -r -- "  User $user"
      print -r -- "  HostName $host"
      [[ -n $port && $port != 22 ]] && print -r -- "  Port $port"
      [[ -n $key ]] && print -r -- "  IdentityFile $key"
      [[ -n $nota ]] && print -r -- "  # $nota"
      print -r -- "  IdentitiesOnly yes"
      print -r -- ""
    done
  } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" 2>/dev/null
  mv -f "$tmp" "$out"
}

_rodin_ssh_import_config() {
  _rodin_ssh_init
  local cfg="$HOME/.ssh/config" alias line user host port key
  [[ -r $cfg ]] || return 0
  local -a aliases g
  aliases=(${(f)"$(command awk '$1=="Host" {for(i=2;i<=NF;i++) if($i !~ /[*?]/) print $i}' "$cfg" 2>/dev/null)"})
  for alias in "${aliases[@]}"; do
    [[ -n $alias ]] || continue
    if _rodin_ssh_all_rows | command awk -F'|' -v a="$alias" '$2==a {f=1} END{exit(f?0:1)}'; then continue; fi
    if [[ -r "$HOME/.ssh/config" ]]; then
      g=(${(f)"$(command ssh -F "$HOME/.ssh/config" -G "$alias" 2>/dev/null)"})
    else
      g=(${(f)"$(command ssh -G "$alias" 2>/dev/null)"})
    fi
    user="" host="" port="" key=""
    for line in "${g[@]}"; do
      case "$line" in
        user\ *) user=${line#user } ;;
        hostname\ *) host=${line#hostname } ;;
        port\ *) port=${line#port } ;;
        identityfile\ *) [[ -z $key ]] && key=${line#identityfile } ;;
      esac
    done
    [[ -n $host ]] || continue
    [[ -n $port ]] || port=22
    key=${~key}
    [[ -n $key && -r $key ]] || key=""
    _rodin_ssh_add_row fixos "$alias" "${user:-root}" "$host" "$port" "$key" "importado"
  done
  _rodin_ssh_sync
}

_rodin_ssh_print_ls() {
  emulate -L zsh
  _rodin_ssh_init
  print -P "%F{cyan}Contatos SSH%f (~/.config/rodin/ssh/contatos.tsv)"
  printf '%-18s %-26s %-6s %-24s %s\n' APELIDO USUARIO@HOST PORTA CHAVE NOTA
  local src alias user host port key nota
  _rodin_ssh_all_rows | while IFS='|' read -r src alias user host port key nota; do
    [[ -n $alias ]] || continue
    printf '%-18s %-26s %-6s %-24s %s [%s]\n' "$alias" "${user:-root}@$host" "${port:-22}" "${key:-auto}" "${nota:-}" "$src"
  done
}

ssh-contato() {
  emulate -L zsh
  local sub=${1:-ls}; shift 2>/dev/null
  local fixo=0 port="" key="" nota="" alias="" target="" rest
  case "$sub" in
    ls|listar|list)
      _rodin_ssh_print_ls
      ;;
    add|adicionar)
      while (( $# > 0 )); do
        case "$1" in
          -p) port=$2; shift 2 ;;
          -i) key=$2; shift 2 ;;
          -n|--nota) nota=$2; shift 2 ;;
          --fixo) fixo=1; shift ;;
          -*) print -u2 -r -- "ssh-contato: opção desconhecida: $1"; return 2 ;;
          *)
            if [[ -z $alias ]]; then alias=$1; else target=$1; fi
            shift ;;
        esac
      done
      [[ -n $alias && -n $target ]] || { print -u2 -r -- 'uso: ssh-contato add <apelido> <user@host> [-p porta] [-i chave] [-n nota] [--fixo]'; return 2; }
      local user host
      if [[ $target == *@* ]]; then user=${target%%@*}; host=${target#*@}; else user=root; host=$target; fi
      [[ -n $port ]] || port=22
      [[ -n $key ]] || for key in "$HOME/.ssh/id_ed25519" "$HOME/.ssh/id_ecdsa" "$HOME/.ssh/id_rsa"; do [[ -r $key ]] && break; done
      [[ -n $key && -r $key ]] || key=""
      local file=contatos; (( fixo )) && file=fixos
      _rodin_ssh_add_row "$file" "$alias" "$user" "$host" "$port" "$key" "$nota" || return 1
      _rodin_ssh_sync
      print -r -- "contato salvo: $alias → ${user}@${host}:${port}${key:+ (chave ${key:t})}"
      ;;
    rm|remover)
      alias=${1:-}
      [[ -n $alias ]] || { print -u2 -r -- 'uso: ssh-contato rm <apelido>'; return 2; }
      local file tmp removed=0
      for file in contatos fixos; do
        file=$(_rodin_ssh_dir)/$file.tsv
        [[ -f $file ]] || continue
        tmp="$file.$$"
        if command awk -F'|' -v a="$alias" '!/^#/ && $1==a {r=1; next} {print} END{exit(r?0:1)}' "$file" > "$tmp"; then removed=1; fi
        if (( removed )); then mv -f "$tmp" "$file"; else rm -f "$tmp"; fi
      done
      if (( removed )); then _rodin_ssh_sync; print -r -- "contato removido: $alias"; else print -u2 -r -- "ssh-contato: '$alias' não existe"; return 1; fi
      ;;
    renomear)
      local old=${1:-} new=${2:-}
      [[ -n $old && -n $new ]] || { print -u2 -r -- 'uso: ssh-contato renomear <antigo> <novo>'; return 2; }
      local onew=${new//[^A-Za-z0-9._-]/_}
      local file tmp done=0
      for file in contatos fixos; do
        file=$(_rodin_ssh_dir)/$file.tsv
        [[ -f $file ]] || continue
        tmp="$file.$$"
        if command awk -F'|' -v a="$old" -v n="$onew" 'BEGIN{OFS="|"} !/^#/ && $1==a {$1=n; d=1} {print} END{exit(d?0:1)}' "$file" > "$tmp"; then done=1; fi
        if (( done )); then mv -f "$tmp" "$file"; else rm -f "$tmp"; fi
      done
      if (( done )); then _rodin_ssh_sync; print -r -- "contato renomeado: $old → $onew"; else print -u2 -r -- "ssh-contato: '$old' não existe"; return 1; fi
      ;;
    sync)
      _rodin_ssh_sync && print -r -- 'config atualizada: ~/.ssh/config.d/rodin-contatos'
      ;;
    importar|import)
      _rodin_ssh_import_config
      print -r -- 'contatos fixos importados de ~/.ssh/config'
      _rodin_ssh_print_ls
      ;;
    mostrar|cat)
      _rodin_ssh_print_ls
      ;;
    *)
      print -u2 -r -- 'uso: ssh-contato [ls|add|rm|renomear|sync|importar]'
      return 2
      ;;
  esac
}
alias contatos='ssh-contato ls'
ssh-list() { command awk -F'|' '!/^#/ && $1!="" {print $1}' "$(_rodin_ssh_dir)/contatos.tsv" "$(_rodin_ssh_dir)/fixos.tsv" 2>/dev/null; }
alias ssh-config='bat --plain --paging=never "$HOME/.ssh/config" 2>/dev/null || cat "$HOME/.ssh/config"'

ssh-chaves() {
  emulate -L zsh
  _rodin_ssh_init
  local f pub fp comment used
  print -P "%F{cyan}Chaves SSH%f (~/.ssh)"
  for f in "$HOME/.ssh"/*(N.); do
    grep -q 'PRIVATE KEY' "$f" 2>/dev/null || continue
    pub="$f.pub"
    if [[ -f $pub ]]; then
      fp=$(command ssh-keygen -lf "$pub" 2>/dev/null | awk '{print $1" "$2}')
      comment=$(awk '{print $NF}' "$pub" 2>/dev/null)
    else
      fp='(sem .pub)'; comment=''
    fi
    used=$(command awk -F'|' -v k="$f" '!/^#/ && $5==k {print $1}' "$(_rodin_ssh_dir)/contatos.tsv" "$(_rodin_ssh_dir)/fixos.tsv" 2>/dev/null | paste -sd, -)
    printf '  %-22s %s%s%s\n' "${f:t}" "${fp:-?}" "${comment:+ · $comment}" "${used:+ · usado por $used}"
  done
  print -r -- 'Gerar nova: ssh-chave nova <nome> · copiar pública: ssh-chave copiar <nome>'
}
alias chaves='ssh-chaves'

ssh-chave() {
  emulate -L zsh
  local sub=${1:-ls}; shift 2>/dev/null
  case "$sub" in
    nova|new)
      local nome=${1:-} comment=${2:-rodin@Rodin}
      [[ -n $nome ]] || { print -u2 -r -- 'uso: ssh-chave nova <nome> [comentario]'; return 2; }
      mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
      [[ -e "$HOME/.ssh/$nome" ]] && { print -u2 -r -- "ssh-chave: $HOME/.ssh/$nome já existe"; return 1; }
      command ssh-keygen -t ed25519 -a 100 -N '' -C "$comment" -f "$HOME/.ssh/$nome" || return $?
      print -r -- "chave criada: $HOME/.ssh/$nome (.pub em $HOME/.ssh/$nome.pub)"
      ;;
    copiar|cat)
      local nome=${1:-}
      [[ -n $nome ]] || { print -u2 -r -- 'uso: ssh-chave copiar <nome>'; return 2; }
      local f="$HOME/.ssh/$nome"
      [[ -f "$f.pub" ]] || f="$HOME/.ssh/$nome.pub"
      [[ -f $f ]] || { print -u2 -r -- "ssh-chave: $f não existe"; return 1; }
      cat "$f"
      ;;
    ls|listar|*)
      ssh-chaves
      ;;
  esac
}

ssh-keygen() {
  command ssh-keygen "$@"
  local rc=$? f="" i
  if (( rc == 0 )); then
    for (( i=1; i<=$#; i++ )); do
      if [[ ${argv[i]} == -f && $(( i + 1 )) -le $# ]]; then f=${${argv[i+1]}:A}; fi
    done
    f=${f%.pub}
    if [[ -n $f && -r "$f" && -r "$f.pub" ]]; then
      _rodin_ssh_init
      local fp comment db tmp
      fp=$(command ssh-keygen -lf "$f.pub" 2>/dev/null | awk '{print $1" "$2}')
      comment=$(command awk '{print $NF}' "$f.pub" 2>/dev/null)
      db=$(_rodin_ssh_chaves_db)
      tmp="$db.$$"
      command awk -F'|' -v n="${f:t}" '!/^#/ && $1==n {next} {print}' "$db" > "$tmp" 2>/dev/null
      [[ -s $tmp ]] || print -r -- '# nome|caminho|fingerprint|comentario' > "$tmp"
      print -r -- "${f:t}|$f|$fp|$comment" >> "$tmp"
      chmod 600 "$tmp" 2>/dev/null
      mv -f "$tmp" "$db"
      print -u2 -r -- "chave salva: ${f:t} ($fp) em $f"
    fi
  fi
  return $rc
}

_rodin_ssh_learn() {
  local target=$1 key=${2:-} port=${3:-}
  [[ -n $target ]] || return 0
  local user="" host="$target"
  if [[ $target == *@* ]]; then user=${target%%@*}; host=${target#*@}; fi
  local -a g
  if [[ -r "$HOME/.ssh/config" ]]; then
    g=(${(f)"$(command ssh -F "$HOME/.ssh/config" -G "$target" 2>/dev/null)"})
  else
    g=(${(f)"$(command ssh -G "$target" 2>/dev/null)"})
  fi
  local guser="" ghost="" gport="" line k
  local -a idfiles
  for line in "${g[@]}"; do
    case "$line" in
      user\ *) [[ -z $user ]] && user=${line#user } ;;
      hostname\ *) ghost=${line#hostname } ;;
      port\ *) [[ -z $port ]] && port=${line#port } ;;
      identityfile\ *) idfiles+=("${line#identityfile }") ;;
    esac
  done
  [[ -n $host ]] || host=${ghost:-$target}
  [[ -n $user ]] || user=root
  [[ -n $port ]] || port=22
  if [[ -z $key || ! -r $key ]]; then
    for k in "${idfiles[@]}"; do
      k=${~k}
      [[ -r $k ]] && { key=$k; break; }
    done
  fi
  [[ -n $key && -r $key ]] || key=""
  local existing
  existing=$(_rodin_ssh_all_rows | command awk -F'|' -v h="$host" -v u="$user" '$4==h && ($3==u || $3=="") {print $2; exit}')
  [[ -n $existing ]] && return 0
  local base=$target ip=0 alias cand n=2
  [[ $base == *@* ]] && base=${target#*@}
  case "$base" in
    *:*|*.*.*.*) ip=1 ;;
  esac
  if (( ip )); then
    alias="host-${host//[^A-Za-z0-9]/_}"
  else
    alias="${base//[^A-Za-z0-9._-]/_}"
  fi
  [[ -n $alias ]] || alias=srv
  cand=$alias
  while _rodin_ssh_all_rows | command awk -F'|' -v a="$cand" '$2==a {f=1} END{exit(f?0:1)}'; do
    cand="${alias}-$n"; (( n += 1 ))
  done
  alias=$cand
  _rodin_ssh_add_row contatos "$alias" "$user" "$host" "$port" "$key" "aprendido" || return 0
  _rodin_ssh_sync
  print -u2 -r -- "ssh: contato salvo: $alias → ${user}@${host}:${port}${key:+ (chave ${key:t})} · renomeie: ssh-contato renomear $alias <nome>"
}

ssh() {
  emulate -L zsh
  _rodin_ssh_init
  if (( $# == 0 )); then
    local -a linhas
    linhas=(${(f)"$(_rodin_ssh_all_rows | command awk -F'|' '!/^#/ && $2!="" {printf "%s\t%s@%s:%s\t%s [%s]\n", $2, $3, $4, $5, $6, $1}')"})
    if (( ${#linhas} == 0 )); then
      _rodin_ssh_import_config
      linhas=(${(f)"$(_rodin_ssh_all_rows | command awk -F'|' '!/^#/ && $2!="" {printf "%s\t%s@%s:%s\t%s [%s]\n", $2, $3, $4, $5, $6, $1}')"})
    fi
    if (( ${#linhas} == 0 )); then
      print -u2 -r -- 'ssh: nenhum contato salvo ainda. Use: ssh-contato add <apelido> <user@host> [-i chave]'
      return 1
    fi
    if (( $+commands[fzf] )) && [[ -t 0 && -t 1 ]]; then
      local sel a
      sel=$(printf '%s\n' "${linhas[@]}" | command fzf --prompt='Rodin › ssh > ' --no-multi --with-nth=1,2,3) || return 0
      [[ -n $sel ]] || return 0
      a=${sel%%$'\t'*}
      print -r -- "→ ssh $a"
      command ssh "$a"
      return $?
    else
      printf '%s\n' "${linhas[@]}"
      return 0
    fi
  fi
  case "$1" in
    -V|-VV|--version|-h|--help) command ssh "$@"; return $? ;;
  esac
  local -a _unused_argv=("$@")
  local i=1 target="" key="" port="" user_opt=""
  while (( i <= $# )); do
    local a=${argv[i]}
    case "$a" in
      -p) port=${argv[i+1]}; (( i += 2 )) ;;
      -i) key=${argv[i+1]}; (( i += 2 )) ;;
      -l) user_opt=${argv[i+1]}; (( i += 2 )) ;;
      -o|-F|-J|-L|-R|-D|-W|-b|-c|-E|-e|-I|-m|-O|-Q|-S|-w) (( i += 2 )) ;;
      -*) (( i += 1 )) ;;
      *) target=$a; break ;;
    esac
  done
  command ssh "$@"
  local rc=$?
  if [[ -n $target && $rc -ne 255 ]]; then
    if [[ -n $user_opt && $target != *@* ]]; then target="${user_opt}@${target}"; fi
    _rodin_ssh_learn "$target" "$key" "$port" || true
  fi
  return $rc
}

# ── sessões / órfãos ────────────────────────────────────────────────────────
sessoes() {
  emulate -L zsh
  if (( $+commands[tmux] )); then
    local out
    out=$(command tmux ls 2>/dev/null)
    if [[ -n $out ]]; then print -r -- "$out"; else print -r -- 'Nenhuma sessão tmux ativa. O portal cria "rodin" ao abrir o app.'; fi
  else
    print -u2 -r -- 'tmux ausente neste chroot'
  fi
  print -r -- 'Anexar: tmux attach -t <nome> · desanexar: Ctrl-b d · encerrar: tmux kill-session -t <nome>'
}

orfas() {
  emulate -L zsh
  local d pid del fd link cmd
  for d in /proc/[0-9]*(N/); do
    pid=${d:t}
    [[ $pid == $$ ]] && continue
    del=0
    for fd in $d/fd/*(N); do
      link=$(readlink -- "$fd" 2>/dev/null) || continue
      case "$link" in
        /dev/pts/*"(deleted)"*) del=1; break ;;
      esac
    done
    (( del )) || continue
    cmd=$(tr '\0' ' ' < "$d/cmdline" 2>/dev/null | cut -c1-90)
    case "$cmd" in *tmux*) continue ;; esac
    print -r -- "pid=$pid $cmd"
  done
}

matar-orfas() {
  emulate -L zsh
  local d pid del fd link cmd i
  local -a pids cmds
  for d in /proc/[0-9]*(N/); do
    pid=${d:t}
    [[ $pid == $$ ]] && continue
    del=0
    for fd in $d/fd/*(N); do
      link=$(readlink -- "$fd" 2>/dev/null) || continue
      case "$link" in
        /dev/pts/*"(deleted)"*) del=1; break ;;
      esac
    done
    (( del )) || continue
    cmd=$(tr '\0' ' ' < "$d/cmdline" 2>/dev/null | cut -c1-90)
    case "$cmd" in *tmux*) continue ;; esac
    pids+=($pid); cmds+=("$cmd")
  done
  if (( ${#pids} == 0 )); then
    print -r -- 'Nenhuma sessão órfã (PTY morto).'
    return 0
  fi
  for pid in "${pids[@]}"; do kill -TERM "$pid" 2>/dev/null; done
  sleep 0.3
  for pid in "${pids[@]}"; do
    kill -0 "$pid" 2>/dev/null && kill -KILL "$pid" 2>/dev/null
  done
  print -r -- "Encerradas ${#pids} sessão(ões) órfã(s):"
  for (( i=1; i<=${#pids}; i++ )); do
    print -r -- "  pid=${pids[i]} ${cmds[i]}"
  done
}
alias limpar-orfas='matar-orfas'

# ── boot / serviços / agentes ───────────────────────────────────────────────
servicos() {
  if [[ -x /usr/local/sbin/rodin-boot ]]; then
    /usr/local/sbin/rodin-boot status "$@"
  else
    print -u2 -r -- 'rodin-boot ausente em /usr/local/sbin'
    return 1
  fi
}
alias boot-status='servicos'

agentes() {
  if [[ -x /usr/local/bin/rodin-agentes ]]; then
    /usr/local/bin/rodin-agentes "$@"
  else
    print -u2 -r -- 'rodin-agentes ausente em /usr/local/bin'
    return 1
  fi
}

# ── atualizar ───────────────────────────────────────────────────────────────
atualizar() {
  emulate -L zsh
  local FAIL=0 ver
  ver=$(command opencode --version 2>/dev/null | head -1)
  print -r -- "◆ Rodin · atualizar — Arch Linux ARM (chroot rodin) · kernel do host $(uname -r)"
  print -r -- ""
  if (( EUID == 0 )); then
    print -r -- '📦 pacman -Syu'
    if command pacman -Syu --noconfirm; then
      print -r -- '   ✅ pacman ok'
    else
      print -u2 -r -- '   ❌ pacman falhou — veja a saída acima e corrija antes de seguir'
      FAIL=1
    fi
  else
    print -u2 -r -- '   ℹ️  não é root — rode "pacman -Syu" como root'
  fi
  if (( $+commands[gh] )); then
    print -r -- ""
    if command gh auth status >/dev/null 2>&1; then
      print -r -- '🐙 gh extensions'
      command gh extension upgrade --all 2>&1 | tail -3 || print -r -- '   (nada para atualizar)'
    else
      print -r -- '🐙 gh sem login — quando quiser: gh auth login (os clones vão em ~/Projetos)'
    fi
  fi
  [[ -n $ver ]] && print -r -- "" && print -r -- "🧠 OpenCode Rodin: $ver (upgrade é manual; não troco o binário aqui)"
  print -r -- ""
  if (( FAIL == 0 )); then
    print -r -- '✅ atualização concluída'
  else
    print -u2 -r -- '⚠️  atualização terminou com falha — veja as linhas ❌ acima'
  fi
  return $FAIL
}

# ── ajuda ───────────────────────────────────────────────────────────────────
ajuda() {
  print -P "%F{cyan}Rodin · comandos%f"
  cat <<'EOF'
  status                 estado do aparelho, Arch, bateria, rede e sessões
  fetch / rodin-fetch    Arch em pirâmide (fastfetch) + resumo
  sessoes                sessões tmux persistentes (portal)
  orfas / matar-orfas    lista / encerra processos com PTY morto (órfãos)
  servicos               status do boot/serviços (rodin-boot)
  projetos [nome] / pj   repos em ~/Projetos (fzf)
  ssh [alvo]             conecta e aprende contatos; sem args abre menu
  ssh-contato            add/ls/rm/renomear/sync contatos SSH
  ssh-chaves / chaves    chaves em ~/.ssh e onde são usadas
  ssh-chave nova <nome>  gera chave ed25519 e registra
  agentes                instala CLIs oficiais de agentes de IA
  oc [repo]              abre o OpenCode (no repo ou aqui)
  atualizar              pacman -Syu + checagens
  ajuda                  esta lista
EOF
}

# compat
rodin-status() { status }

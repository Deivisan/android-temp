# Kazuma — perfil zsh do chroot Arch Linux ARM (rodin), root
# Base: DevSan-Zsh · perfil rodin (prompt nativo, sem starship, historico off por padrao)
[[ -o interactive ]] || return 0

# PATH: ~/.local/bin e bun (se existirem) primeiro
typeset -U path PATH
[[ -d "$HOME/.local/bin" ]] && path=("$HOME/.local/bin" "${path[@]}")
if [[ -d "$HOME/.bun/bin" ]]; then
  export BUN_INSTALL="$HOME/.bun"
  path=("$BUN_INSTALL/bin" "${path[@]}")
fi
export PATH

# Prompt nativo: ▲ KAZUMA › caminho ❯  (ASCII/fallback quando preciso)
unsetopt prompt_subst
setopt prompt_percent no_beep
typeset -g _kz_locale="${LC_ALL:-${LC_CTYPE:-${LANG:-C}}}"
if [[ ${DEVSAN_RODIN_ASCII:-0} == 1 || ${TERM:-dumb} == dumb || ${_kz_locale:l} != (*utf-8*|*utf8*) ]]; then
  PROMPT='^ KAZUMA > %20<...<%2~%<< > '
else
  PROMPT='%F{cyan}▲ KAZUMA%f › %F{green}%20<…<%2~%<<%f %(?.%F{green}❯.%F{red}❯)%f '
fi
RPROMPT=''
unset _kz_locale

# Historico: desligado por padrao (opt-in com DEVSAN_RODIN_HISTORY=1)
unset HISTFILE
HISTSIZE=0
SAVEHIST=0
unsetopt share_history inc_append_history inc_append_history_time append_history
if [[ ${DEVSAN_RODIN_HISTORY:-0} == 1 ]]; then
  typeset -g _kz_hist="$HOME/.zsh_history_kazuma"
  if [[ ! -L $_kz_hist && ! -e $_kz_hist ]]; then
    ( umask 077; setopt noclobber; : > "$_kz_hist" ) 2>/dev/null
  fi
  if [[ -f $_kz_hist && ! -L $_kz_hist && -O $_kz_hist ]] \
    && [[ "$(command stat -c '%a' -- "$_kz_hist" 2>/dev/null)" == 600 ]]; then
    HISTFILE="$_kz_hist"
    HISTSIZE=2000
    SAVEHIST=2000
    setopt hist_ignore_space hist_ignore_all_dups hist_save_no_dups
  fi
  unset _kz_hist
fi

# Aliases de ferramentas (so quando instaladas)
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
alias node='echo "❌ Use bun! (node não está instalado aqui)" && false'
alias npm='echo "❌ Use bun! (npm não está instalado aqui)" && false'
alias npx='echo "❌ Use bunx!" && false'
alias reload='source ~/.zshrc'
alias rezsh='exec zsh'
alias zshconfig='bat --plain --paging=never ~/.zshrc 2>/dev/null || cat ~/.zshrc'
alias kazumaprompt='bat --plain --paging=never ~/.config/opencode/KAZUMA.md 2>/dev/null || cat ~/.config/opencode/KAZUMA.md'

# projetos — launcher dos repos em ~/Projetos (fzf se houver)
projetos() {
  emulate -L zsh
  local root="$HOME/Projetos" d
  local -a repos
  [[ -d $root ]] || { print -u2 -r -- "projetos: $root não existe"; return 1; }
  for d in "$root"/*(N/); do
    [[ -d "$d/.git" || -f "$d/.git" ]] && repos+=("${d:A}")
  done
  if (( ${#repos} == 0 )); then
    builtin cd -- "$root"
    print -r -- 'Nenhum repo em ~/Projetos ainda. Depois de "gh auth login": gh repo clone <repo> ~/Projetos/<nome>'
    return 0
  fi
  if (( $+commands[fzf] )) && [[ -t 0 && -t 1 ]]; then
    local sel
    sel=$(print -rl -- "${repos[@]}" | command fzf --prompt='Kazuma › projetos > ' --no-multi) || { builtin cd -- "$root"; return 0; }
    [[ -n $sel ]] && builtin cd -- "$sel"
  else
    builtin cd -- "$root"
    print -rl -- "${repos[@]}"
  fi
}
alias pj='projetos'

# oc — abre o OpenCode (binario ou pasta de repo em ~/Projetos)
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

# ssh — sem argumentos lista os hosts do ~/.ssh/config (fzf); com argumentos chama ssh normal
ssh() {
  if (( $# == 0 )) && [[ -f "$HOME/.ssh/config" ]]; then
    local h
    h=$(command awk '$1=="Host" && $2 !~ /[*?]/ {print $2}' "$HOME/.ssh/config" 2>/dev/null | command fzf --prompt='ssh > ' 2>/dev/null)
    if [[ -n $h ]]; then command ssh "$h"; else return 0; fi
    return
  fi
  command ssh "$@"
}
alias ssh-list='awk '\''$1=="Host" && $2!="*" {print $2}'\'' "$HOME/.ssh/config" 2>/dev/null | sort -u'
alias ssh-config='bat --plain --paging=never "$HOME/.ssh/config" 2>/dev/null || cat "$HOME/.ssh/config"'

# atualizar — pacman -Syu + checagens do chroot (rodin); mensagens claras em PT-BR
atualizar() {
  emulate -L zsh
  local FAIL=0 ver
  ver=$(command opencode --version 2>/dev/null | head -1)
  print -r -- "🦞 Kazuma · atualizar — Arch Linux ARM (chroot rodin) · kernel do host $(uname -r)"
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

# status rápido do chroot
kazuma-status() {
  print -r -- "Kazuma · $(hostname 2>/dev/null || echo KAZUMA) · $(uname -m) · $(uname -r)"
  [[ -f /etc/os-release ]] && . /etc/os-release && print -r -- "${PRETTY_NAME:-Arch Linux ARM}"
  command df -h / 2>/dev/null | tail -1
  local t
  for t in git gh curl opencode eza bat fd rg fzf zoxide bun; do
    if (( $+commands[$t] )); then print -r -- "$t: ok"; else print -r -- "$t: ausente"; fi
  done
}
alias status='kazuma-status'
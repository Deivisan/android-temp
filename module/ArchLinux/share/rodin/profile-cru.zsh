# Rodin · edição Cru — Arch Linux ARM puro no chroot, usuário root
# Sem agente, sem atalhos mágicos: só um Arch funcional.
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/system/bin"
export LANG="${LANG:-C.UTF-8}"
export TERM="${TERM:-xterm-256color}"
unsetopt prompt_subst
setopt prompt_percent no_beep
PROMPT='%F{cyan}root@Rodin%f:%F{blue}%~%f %# '
RPROMPT=''
alias ll='ls -lah'
alias la='ls -a'
alias l='ls -lah'
alias ..='cd ..'
alias ...='cd ../..'
alias atualizar='pacman -Syu'

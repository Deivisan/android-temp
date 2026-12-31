# Rodin — perfil zsh do chroot Arch Linux ARM (rodin), root
# Escolhe a edição: cru (Arch puro, root) ou agentic (IA pessoal do dispositivo).
[[ -o interactive ]] || return 0
typeset -g _rd_ed="agentic"
if [[ -r "$HOME/.config/rodin/edition" ]]; then
  _rd_ed="${$(<$HOME/.config/rodin/edition):l}"
fi
_rd_ed="${_rd_ed//[[:space:]]/}"
case "$_rd_ed" in
  cru)
    [[ -r "$HOME/.config/rodin/profile-cru.zsh" ]] && source "$HOME/.config/rodin/profile-cru.zsh"
    ;;
  *)
    [[ -r "$HOME/.config/rodin/profile-agentic.zsh" ]] && source "$HOME/.config/rodin/profile-agentic.zsh"
    ;;
esac
unset _rd_ed

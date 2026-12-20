# Switch interactive terminals to Zsh when it is available.
[[ $- == *i* ]] || return
if [[ -t 1 ]] && command -v zsh >/dev/null; then
  exec zsh
fi

export EDITOR=nvim VISUAL=nvim
export PATH="$HOME/.local/bin:$PATH"
[[ ! -r "$HOME/.aliases" ]] || source "$HOME/.aliases"

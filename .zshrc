# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

[[ -o interactive ]] || return
export DOTS_SHELL_ACTIVE=1
typeset -U path
source "$HOME/.zsh/env"

HISTFILE="$HOME/.zsh_history"
HISTSIZE=5000
SAVEHIST=5000
setopt sharehistory completealiases hist_ignore_dups

autoload -Uz compinit
compinit -i
[[ ! -r "$BUN_INSTALL/_bun" ]] || source "$BUN_INSTALL/_bun"
if command -v git-flow >/dev/null && [[ -r ~/.zsh/git-flow-completion-master/git-flow-completion.zsh ]]; then
  source ~/.zsh/git-flow-completion-master/git-flow-completion.zsh
fi
source "$HOME/.zsh/zsh-keybinding"

if command -v zoxide >/dev/null; then
  eval "$(zoxide init zsh)"
fi
if command -v starship >/dev/null; then
  eval "$(starship init zsh)"
fi
source "$HOME/.aliases"

# Prefer packaged plugins. Load highlighting last and only once.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=242'
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  for base in /usr/share/zsh/plugins /usr/share "$HOME/.zsh"; do
    if [[ -r "$base/$plugin/$plugin.zsh" ]]; then
      source "$base/$plugin/$plugin.zsh"
      break
    fi
  done
done
unset plugin base

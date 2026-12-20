# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

[[ $- == *i* ]] || return
[[ -z ${ZSH_VERSION-} ]] || return

# Only hand off a fresh Omarchy terminal. Keep nested Bash and bash -ic working.
if [[ -d /usr/share/omarchy && -t 0 && -t 1 && -z ${BASH_EXECUTION_STRING-} &&
      ${BASH_SOURCE[1]-} == "" && -z ${DOTS_SHELL_ACTIVE-} ]] &&
    command -v zsh >/dev/null; then
  exec zsh
fi

export DOTS_SHELL_ACTIVE=1
source "$HOME/.zsh/env"
bind 'set completion-ignore-case on'
if command -v zoxide >/dev/null && ! declare -F z >/dev/null; then
  eval "$(zoxide init bash)"
fi
if [[ ${STARSHIP_SHELL-} != bash ]] && command -v starship >/dev/null; then
  eval "$(starship init bash)"
fi
source "$HOME/.aliases"

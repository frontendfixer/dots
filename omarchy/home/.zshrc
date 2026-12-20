export EDITOR=nvim VISUAL=nvim SUDO_EDITOR=nvim

typeset -U path
path=("$HOME/.local/bin" $path)
if [[ -d "$HOME/.local/share/pnpm" ]]; then
  export PNPM_HOME="$HOME/.local/share/pnpm"
  path=("$PNPM_HOME" $path)
fi

# Expo local Android builds.
if [[ -d "$HOME/Android/Sdk" ]]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
  path+=("$ANDROID_HOME/platform-tools" "$ANDROID_HOME/cmdline-tools/latest/bin")
fi
if [[ -d /usr/lib/jvm/java-17-openjdk ]]; then
  export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
  path+=("$JAVA_HOME/bin")
fi

HISTFILE="$HOME/.zsh_history"
HISTSIZE=5000
SAVEHIST=5000
setopt sharehistory completealiases

[[ ! -r "$HOME/.aliases" ]] || source "$HOME/.aliases"
[[ ! -r "$HOME/.zsh/zsh-keybinding" ]] || source "$HOME/.zsh/zsh-keybinding"

if command -v zoxide >/dev/null; then
  eval "$(zoxide init zsh)"
fi
if command -v starship >/dev/null; then
  eval "$(starship init zsh)"
fi

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=242'
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  plugin_path="/usr/share/zsh/plugins/$plugin/$plugin.zsh"
  [[ ! -r "$plugin_path" ]] || source "$plugin_path"
done
unset plugin plugin_path

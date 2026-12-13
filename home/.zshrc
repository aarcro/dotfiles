# Portable ~/.zshrc (used on non-Nix / ephemeral machines via homeshick)
# On Nix machines, Home Manager generates ~/.zshrc and sources ~/.shell_common directly.

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY

# Emacs keybindings & completion
bindkey -e
autoload -Uz compinit && compinit -C

# Default editor fallback
: "${VISUAL:=vim}"
export VISUAL

# Simple portable prompt
PROMPT='%F{green}%n@%m%f:%F{cyan}%~%f%# '

# Shared aliases, dircolors, SSH agent helper, and functions
if [[ -r "$HOME/.shell_common" ]]; then
  source "$HOME/.shell_common"
fi

# Homeshick (if installed on ephemeral machine)
if [[ -r "$HOME/.homesick/repos/homeshick/homeshick.sh" ]]; then
  source "$HOME/.homesick/repos/homeshick/homeshick.sh"
fi

# Optional machine-local overrides
if [[ -r "$HOME/.zshrc.local" ]]; then
  source "$HOME/.zshrc.local"
fi

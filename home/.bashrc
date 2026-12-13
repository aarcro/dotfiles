# Portable ~/.bashrc (for bash-only / ephemeral machines and bash subshells)

# Only run interactive setup in interactive shells
case $- in
  *i*) ;;
  *) return ;;
esac

# History & window size
HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=10000
shopt -s histappend
shopt -s checkwinsize

# Default editor fallback
: "${VISUAL:=vim}"
export VISUAL

# Make less more friendly for non-text input files
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# Chroot detection (Debian/Ubuntu)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
  debian_chroot=$(cat /etc/debian_chroot)
fi

# Portable colored prompt with git branch
case "$TERM" in
  xterm*|screen*|tmux*|rxvt*|ansi)
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;36m\]\w\[\033[00m\]\[\033[0;36m\]$(git branch 2>/dev/null | sed -n "s/^\* \(.*\)/ (\1)/p")\[\033[00m\]\$ '
    ;;
  *)
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
    ;;
esac

if [ -n "${UV_ENV:-}" ]; then
  PS1="(uv) $PS1"
fi

# Completions
if [ -f /etc/bash_completion ]; then
  . /etc/bash_completion
fi
if [ -r "$HOME/bin/django_bash_completion" ]; then
  . "$HOME/bin/django_bash_completion"
fi
if [ -r "$HOME/.homesick/repos/homeshick/homeshick.sh" ]; then
  . "$HOME/.homesick/repos/homeshick/homeshick.sh"
fi
if [ -r "$HOME/.homesick/repos/homeshick/completions/homeshick-completion.bash" ]; then
  . "$HOME/.homesick/repos/homeshick/completions/homeshick-completion.bash"
fi

# fzf bash integration if available
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash 2>/dev/null)" || true
fi

# Shared aliases, dircolors, SSH agent helper, and functions
if [ -r "$HOME/.shell_common" ]; then
  . "$HOME/.shell_common"
fi

# Optional machine-local overrides
if [ -r "$HOME/.bashrc.local" ]; then
  . "$HOME/.bashrc.local"
elif [ -r "$HOME/.bashrc_local" ]; then
  . "$HOME/.bashrc_local"
fi

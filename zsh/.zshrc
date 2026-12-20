# XDG config directory
ZSH_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"

# Load environment variables
source "$ZSH_CONFIG/environment.zsh"

# Load PATHs
source "$ZSH_CONFIG/paths.zsh"

# Load plugins (includes oh-my-zsh)
source "$ZSH_CONFIG/plugins.zsh"

# Load fzf (after oh-my-zsh for fzf-tab to work)
source "$ZSH_CONFIG/fzf.zsh"

# Load Atuin after fzf for Ctrl+R (history) and Ctrl+T (resume agent threads).
command -v atuin >/dev/null && eval "$(atuin init zsh)"

# Load aliases
source "$ZSH_CONFIG/aliases.zsh"
[[ -f "$ZSH_CONFIG/aliases-secret.zsh" ]] && source "$ZSH_CONFIG/aliases-secret.zsh"

# Fortune with cowsay on terminal start
if command -v fortune &>/dev/null && command -v cowsay &>/dev/null; then
    fortune | cowsay
fi

eval "$(direnv hook zsh)"

# broot's `br` shell function. `broot --install` generates the launcher file,
# so it is missing until that has run once on this machine.
# An `if` keeps the exit status 0 when the file is missing. As the last line of
# this file, `[[ -f ... ]] && source ...` would leave status 1 for the first prompt.
if [[ -f "$HOME/.config/broot/launcher/bash/br" ]]; then
    source "$HOME/.config/broot/launcher/bash/br"
fi

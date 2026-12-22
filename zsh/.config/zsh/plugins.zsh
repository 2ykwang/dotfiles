# Oh-My-Zsh configuration
export ZSH="$HOME/.oh-my-zsh"
export ZSH_THEME="nicoulaj"

# Plugins (loaded by oh-my-zsh)
# Note: fzf-tab must be loaded before zsh-autosuggestions and zsh-syntax-highlighting
plugins=(
    git
    fzf-tab
    zsh-autosuggestions
    zsh-syntax-highlighting
    zsh-interactive-cd
    alias-finder
)

# Plugin settings
ASIDE_PROVIDER=copilot
ASIDE_MODEL=claude-sonnet-5.5
ASIDE_KEY='^G'
ASIDE_REPLY_COLOR=yellow
zstyle ':omz:plugins:alias-finder' autoload yes

# Load Oh-My-Zsh
[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

if [[ -f "${HOMEBREW_PREFIX}/share/zsh-aside/zsh-aside.plugin.zsh" ]]; then
    source "${HOMEBREW_PREFIX}/share/zsh-aside/zsh-aside.plugin.zsh"
fi

# Environment
export LANG="ko_KR.UTF-8"
export GPG_TTY=$TTY
export PAGER="less"
export LESS="-R"
export LSCOLORS="Gxfxcxdxbxegedabagacad" # ls
export LS_COLORS="di=1;36:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43" # the same colors for eza and completion
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml" # macOS default is ~/Library/Application Support

# PATH. (N) skips directories that don't exist.
eval "$(/opt/homebrew/bin/brew shellenv)"
path=(~/.cargo/bin(N) $HOMEBREW_PREFIX/opt/libpq/bin(N) ~/go/bin(N) ~/.local/bin $path)
eval "$(mise activate zsh)"

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_verify share_history

# Navigation and input
setopt auto_cd auto_pushd pushd_ignore_dups pushd_minus
setopt interactive_comments long_list_jobs no_flow_control
WORDCHARS='' # word movement stops at / and other punctuation

# Completion
setopt always_to_end complete_in_word
zmodload zsh/complist
fpath=(~/.local/share/zsh/site-functions $fpath) # written by mise/tasks/bootstrap.sh
autoload -Uz compinit bashcompinit
compinit -i && bashcompinit
complete -C aws_completer aws
zstyle ':completion:*:*:*:*:*' menu select
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' use-cache yes

# Keys
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
# Arrows, Home and End send a different code in each cursor key mode. tmux has its own Home and End.
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line '^[OH' beginning-of-line '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line '^[OF' end-of-line '^[[4~' end-of-line
bindkey '^[[5~' up-line-or-history            # Page Up
bindkey '^[[6~' down-line-or-history          # Page Down
bindkey '^[[3~' delete-char                   # Delete
bindkey '^[[3;5~' kill-word                   # Ctrl+Delete
bindkey '^[[1;5C' forward-word                # Ctrl+Right
bindkey '^[[1;5D' backward-word               # Ctrl+Left
bindkey '^[[Z' reverse-menu-complete          # Shift+Tab
bindkey '^X^E' edit-command-line
bindkey '^[m' copy-prev-shell-word            # Alt+M
bindkey '^[w' kill-region                     # Alt+W
bindkey -s '^[l' '^qls\n'                     # Alt+L
bindkey ' ' magic-space

# Escape special characters in typed and pasted URLs
autoload -Uz bracketed-paste-magic url-quote-magic
zle -N bracketed-paste bracketed-paste-magic
zle -N self-insert url-quote-magic

# Prompt. Left: path inside the repository. Right: repository, branch and changes.
setopt prompt_subst
autoload -Uz add-zsh-hook vcs_info
add-zsh-hook precmd vcs_info
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:*:*' check-for-changes true
zstyle ':vcs_info:*:*' unstagedstr '!'
zstyle ':vcs_info:*:*' stagedstr '+'
zstyle ':vcs_info:*:*' formats '%S' '%r/%s/%b %u%c'
zstyle ':vcs_info:*:*' actionformats '%S' '%r/%s/%b %u%c (%a)'
zstyle ':vcs_info:*:*' nvcsformats '%~' ''
PROMPT='%(0?.%F{71}.%F{124})${SSH_TTY:+[%n@%m]}%B%30<..<${vcs_info_msg_0_%%.}%<<%(!.❯❯❯.❯)%b%f '
RPROMPT='%F{242}${vcs_info_msg_1_}%f'

# Tell the terminal the tab title, and the directory where new tabs should open.
# tmux names its own windows, so this skips it.
if [[ $TERM == xterm* ]]; then
  _report_directory() {
    setopt localoptions extended_glob no_multibyte
    print -Pn '\e]2;%n@%m:%~\a\e]1;%15<..<%~%<<\a'
    print -n "\e]7;file://$HOST${PWD//(#m)[^a-zA-Z0-9\/_.-]/%${(l:2::0:)$(([##16]#MATCH))}}\e\\"
  }
  _report_command() { print -rn -- $'\e]2;'${(V)1[1,100]}$'\a\e]1;'${(V)1%% *}$'\a' }
  add-zsh-hook precmd _report_directory
  add-zsh-hook preexec _report_command
fi

# Plugins. fzf-tab must load before the other two.
source ~/.local/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
source ~/.local/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source ~/.local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# fzf. Load it after fzf-tab: it handles `**<Tab>` and passes any other Tab on.
export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border=rounded --info=inline --preview-window=right:50%:wrap"
export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range=:500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza -la --color=always {} | head -50'"
zstyle ':fzf-tab:*' fzf-flags --height=40% --layout=reverse --border=rounded
zstyle ':fzf-tab:*' switch-group ',' '.'
zstyle ':fzf-tab:complete:ls:*' fzf-preview 'eza -la --color=always $realpath'
zstyle ':fzf-tab:complete:*:*' fzf-preview '
  if [[ -d $realpath ]]; then
    eza -la --color=always $realpath
  elif [[ -f $realpath ]]; then
    bat --style=numbers --color=always --line-range=:200 $realpath
  fi
'
source <(fzf --zsh)

# Load Atuin after fzf, so it takes Ctrl+R (history) and Ctrl+T (agent threads).
eval "$(atuin init zsh)"
eval "$(direnv hook zsh)"

# Aliases
alias dot="mise -C ~/dotfiles run" # dot check, dot update, dot upgrade
alias ls="ls -G"
alias l="ls -lah"
alias la="ls -lAh"
alias ll="ls -lh"
alias ...="../.."
alias ....="../../.."
alias diff="diff --color"
alias grep="grep --color=auto --exclude-dir={.git,.idea,.tox,.venv,venv}"
alias g="git"
alias ga="git add"
alias gc="git commit --verbose"
alias gco="git checkout"
alias glo="git log --oneline --decorate"
alias gpr="git pull --rebase"
alias gst="git status"
alias lg="lazygit"
alias local-conn="docker exec -it app bash"
history() { fc -l "${@:-1}" } # all entries, not only the last 16

# Machine-local settings and secrets, kept out of the repository
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

fortune | cowsay

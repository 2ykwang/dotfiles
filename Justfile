# dotfiles

set shell := ["bash", "-cu"]

packages := "zsh vim tmux git ghostty gnupg claude codex agents lazygit herdr zed rex pi atuin"

# Show available commands
default:
    @just --list

# Run all setup steps
all: brew link plugins claude rex hooks configure
    @echo "Setup complete! Restart your shell or run: exec zsh"

# Create symlinks using GNU Stow
link:
    @mkdir -p ~/.config/zsh ~/.config/ghostty ~/.config/lazygit ~/.config/herdr ~/.config/zed ~/.config/rex ~/.gnupg ~/.claude/skills ~/.codex ~/.agents/skills ~/.pi/agent/extensions ~/.atuin
    @chmod 700 ~/.gnupg ~/.atuin
    @for pkg in {{ packages }}; do stow -v --restow "$pkg"; done
    @sed -i '' "s|pinentry-program .*|pinentry-program $(brew --prefix)/bin/pinentry-mac|" gnupg/.gnupg/gpg-agent.conf
    @echo "Symlinks created"

# Pull the latest changes, relink, and install Brewfile packages that are missing
update:
    @git pull --ff-only
    @# A new just process reads the Justfile that the pull brought in.
    @just link
    @brew bundle check --no-upgrade --file=Brewfile >/dev/null || brew bundle install --no-upgrade --file=Brewfile

# Remove symlinks
unlink:
    @for pkg in {{ packages }}; do stow -v --delete "$pkg"; done
    @echo "Symlinks removed"

# Install Homebrew and packages
brew:
    @bash scripts/brew.sh

# Install ZSH, Tmux and Herdr plugins
plugins:
    @bash scripts/plugins.sh

# Install Claude Code via the native installer (skips if already installed)
claude:
    @bash scripts/claude.sh

# Install Rex's agent skill and hooks, then reload its config
rex:
    @bash scripts/rex.sh

# Install the pre-commit and pre-push git hooks into .git/hooks (once per clone)
hooks:
    @pre-commit install

# Configure git user settings (interactive)
configure:
    @bash scripts/configure.sh

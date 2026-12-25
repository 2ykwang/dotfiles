#!/bin/bash
#MISE description="Install what has no declarative form (part of mise bootstrap)"
# Runs on every bootstrap, so each step has to be safe to repeat.

set -eo pipefail

# The native installer puts the launcher at ~/.local/bin/claude, which may not
# be on PATH until the shell restarts.
if ! command -v claude &>/dev/null && [[ ! -x ~/.local/bin/claude ]]; then
    curl -fsSL https://claude.ai/install.sh | bash
fi

# Writes the skill to ~/.claude/skills and ~/.agents/skills, and the
# SessionStart hook to ~/.claude/settings.json and ~/.codex/hooks.json.
if command -v rex &>/dev/null; then
    rex skill setup >/dev/null
    rex config reload >/dev/null
fi

# The gh-stack skill runs this extension.
if [[ ! -d ~/.local/share/gh/extensions/gh-stack ]]; then
    gh extension install github/gh-stack
fi

# Homebrew formulas bring zsh completions along. Tools installed by mise don't.
completions=~/.local/share/zsh/site-functions
mkdir -p "$completions"
atuin gen-completions --shell zsh >"$completions/_atuin"
bat --completion zsh >"$completions/_bat"
delta --generate-completion zsh >"$completions/_delta"
gh completion --shell zsh >"$completions/_gh"
rg --generate complete-zsh >"$completions/_rg"
rustup completions zsh >"$completions/_rustup"
uv generate-shell-completion zsh >"$completions/_uv"
uvx --generate-shell-completion zsh >"$completions/_uvx"
for tool in dive gitleaks golangci-lint; do
    "$tool" completion zsh >"$completions/_$tool"
done

cd ~/dotfiles && pre-commit install

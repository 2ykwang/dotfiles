#!/bin/bash
# Install Rex's agent skill and hooks, then load ~/.config/rex/init.lua

set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib.sh"

main() {
    if ! command -v rex &>/dev/null; then
        warn "rex not found, skipping Rex setup"
        return
    fi

    # Writes the skill to ~/.claude/skills and ~/.agents/skills, and the
    # SessionStart hook to ~/.claude/settings.json and ~/.codex/hooks.json.
    rex skill setup >/dev/null || die "Failed to install Rex's agent skill"
    ok "Rex agent skill and hooks installed"

    rex config reload >/dev/null || die "Failed to reload Rex config"
    ok "Rex config reloaded"
    info "Apply fonts and colors with 'Apply Dotfiles Settings' in the Rex command palette, or 'rex do apply_dotfiles_settings' with Remote Control on"
}

main

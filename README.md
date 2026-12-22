# dotfiles

macOS dotfiles managed with GNU Stow and a Justfile.

## Install

```sh
git clone https://github.com/2ykwang/dotfiles ~/dotfiles
cd ~/dotfiles
bash scripts/brew.sh   # Homebrew + Brewfile packages (installs stow, just)
just link plugins claude rex hooks configure
```

Install this repository at `~/dotfiles`. Stow uses its parent directory as the
link target.

After the first setup, `just all` runs every step at once. To apply later
changes on a machine that is already set up, run `just update`.

## Commands

| command                     | description                                                               |
| --------------------------- | ------------------------------------------------------------------------- |
| `just link` / `just unlink` | create/remove symlinks with stow                                          |
| `just update`               | pull, relink, and install missing Brewfile packages without upgrading     |
| `just brew`                 | install Homebrew and Brewfile packages, upgrading outdated ones           |
| `just plugins`              | oh-my-zsh, zsh plugins, tmux (tpm), Herdr plugins                         |
| `just claude`               | Claude Code via the official curl installer; skipped if already installed |
| `just rex`                  | Rex skill and SessionStart hook for Claude and Codex, then config reload  |
| `just hooks`                | install the pre-commit git hook, once per clone (gitleaks, shellcheck)    |
| `just configure`            | interactive git user / GPG signing setup                                  |

## Layout

Each top-level directory is a stow package mirroring `$HOME`:
`zsh`, `vim`, `tmux`, `git`, `ghostty`, `gnupg`, `lazygit`, `claude`, `codex`, `agents`, `herdr`, `zed`, `rex`, `pi`, `atuin`.

- `atuin/.atuin/` contains the Atuin config and a custom `codex-dark` theme. History, keys and logs stay outside the repository.
- `claude/.claude/` — Claude Code global settings (`CLAUDE.md`, `settings.json`, path-scoped `rules/`), linked into `~/.claude`
- `codex/.codex/AGENTS.md` is a relative symlink to `claude/.claude/CLAUDE.md`, so Claude and Codex share one global instruction file, coding rules included.
- `agents/.agents/skills/`: skills shared by Claude and Codex. Codex reads them from `~/.agents/skills`; relative symlinks in `claude/.claude/skills/` expose them to Claude.
- The Claude statusline resolves `scripts/statusline.py` from the repository behind
  the `~/.claude/settings.json` symlink.
- `ghostty/.config/ghostty/themes/zed-macos-classic-dark` holds the terminal colors for Ghostty and Rex. Rex keeps appearance in the app, so after `just rex`, run **Apply Dotfiles Settings** from the Rex command palette (or `rex do apply_dotfiles_settings` with Remote Control on) to apply the theme, font and other settings in `rex/.config/rex/init.lua`.
- `pi/.pi/agent/`: Pi settings (`settings.json`), `pi-web-access` config (`web-search.json`), `APPEND_SYSTEM.md`, user extensions, and a `codex-dark` theme matching Atuin, linked into `~/.pi/agent`. Set search provider API keys through environment variables, not in `web-search.json`.
- `zsh/.config/zsh/aliases-secret.zsh` — machine-local secrets, untracked; `.zshrc` sources it only when present
- `.claude/skills/brew-update/` — project skill; run `/brew-update` in this repo to sync the Brewfile with installed packages

## Git / GPG

`just configure` sets git user, signing key and defaults.
GPG key setup: [GitHub guide](https://docs.github.com/en/authentication/managing-commit-signature-verification/generating-a-new-gpg-key)

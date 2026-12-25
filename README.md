# dotfiles

macOS (Apple Silicon) setup, declared in one [mise](https://mise.jdx.dev) config.

```text
mise/config.toml   tools, apps, links, Git and macOS settings, commands
mise/mise.lock     pinned CLI tool versions (mise/locks/ holds their dependencies)
mise/tasks/        installers that have no declarative form
home/              mirrors $HOME: home/.zshrc is linked to ~/.zshrc
```

## Install

Install [Homebrew](https://brew.sh), then:

```sh
brew install mise git
git clone https://github.com/2ykwang/dotfiles ~/dotfiles
cd ~/dotfiles && mise bootstrap
```

Set the identity Git commits with. It stays out of the repository:

```sh
git config --global user.name "..."
git config --global user.email "..."
```

1Password signs the commits. Sign in to the app, turn on its SSH agent under **Settings > Developer**, and add the key to `~/.config/1Password/ssh/agent.toml`:

```toml
[[ssh-keys]]
vault = "<vault name>"
item = "Git Signing"
```

## Use

| command       | description                                                 |
| ------------- | ----------------------------------------------------------- |
| `dot check`   | list what differs from the declared state                   |
| `dot update`  | pull the repository and apply it, without raising versions  |
| `dot upgrade` | upgrade tools, packages, plugins and apps to newer versions |

- To add a tool, app or setting, edit `mise/config.toml` and run `mise bootstrap`. Add `--dry-run` to preview it.
- Add global npm packages to the config as `"npm:<name>"`. A Node upgrade drops what `npm install -g` installed.
- To add a config file, put it in `home/` at the path it has under `~` and run `mise bootstrap`.
- Removing a package from the config doesn't uninstall it.
- `mise bootstrap packages import -g --dry-run` lists installed formulas that the config doesn't declare.
- `dot upgrade` rewrites `mise.lock` and `mise/locks/`, so commit them afterwards.

## Notes

- `~/.zshrc.local` holds machine-local settings and secrets. `.zshrc` sources it when it exists.
- `home/.codex/AGENTS.md` links to `home/.claude/CLAUDE.md`, so Claude and Codex share one instruction file.
- Ghostty and Rex share the colors in `home/.config/ghostty/themes/`. Rex keeps appearance in the app, so run **Apply Dotfiles Settings** from its command palette after a change.
- Set Pi's search provider API keys through environment variables, not in `web-search.json`.

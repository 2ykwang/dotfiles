# Working in this repository

`mise bootstrap` sets up a Mac from `mise/config.toml`. This repository is public.

```text
mise/config.toml   tools, apps, links, Git and macOS settings, commands
mise/mise.lock     pinned CLI tool versions, generated (mise/locks/ holds their dependencies)
mise/tasks/        installs that can't be declared
home/              mirrors $HOME: home/.zshrc is linked to ~/.zshrc
```

## Making changes

- Declare tools, apps, links, Git settings and macOS settings in `mise/config.toml`. Use `mise/tasks/bootstrap.sh` only for what can't be declared.
- Put a config file in `home/` at the path it has under `~`. Editing a linked file changes this Mac right away.
- After changing `[tools]`, run `mise lock --global`. Don't edit `mise.lock` by hand.
- Declare global npm packages as `"npm:<name>"`. A Node upgrade drops what `npm install -g` installed.
- Set `adopt = true` on a cask whose app may already be installed by hand.
- Removing a package from the config doesn't uninstall it.

## Checking

- `dot` is an alias for interactive shells. Run `mise -C ~/dotfiles run check` to preview what would change.
- Run `pre-commit run --all-files` before you finish.
- `mise bootstrap packages import -g --dry-run` lists installed formulas that the config doesn't declare.

## Keeping private data out

- Don't add secrets, names, emails, server addresses, private repository names or absolute home paths.
- These files stay on each machine: `~/.zshrc.local`, `~/.gitconfig`, `~/.ssh/config`, `~/.config/1Password/ssh/agent.toml`.
- Set Pi's search provider API keys through environment variables, not in `web-search.json`.

## Agent instructions

- `home/.codex/AGENTS.md` links to `home/.claude/CLAUDE.md`. Don't use syntax there that Codex can't read, such as `@import`.
- Put language rules in `home/.claude/rules/<language>.md` with `paths` frontmatter. Codex finds them through the code section of `CLAUDE.md`.
- Skills live in `2ykwang/agent-skills`, not here.
- Write only lasting rules, one or two direct sentences each. Leave out background, research and experiment notes.

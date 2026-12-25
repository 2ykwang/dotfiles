# dotfiles

macOS (Apple Silicon) setup, declared in [`mise/config.toml`](mise/config.toml) and applied with [mise](https://mise.jdx.dev).

## Install

1. Install [Homebrew](https://brew.sh), then:

   ```sh
   brew install mise git
   git clone https://github.com/2ykwang/dotfiles ~/dotfiles
   cd ~/dotfiles && mise bootstrap
   ```

2. Set your Git identity:

   ```sh
   git config --global user.name "..."
   git config --global user.email "..."
   ```

3. Sign in to 1Password and turn on its SSH agent under **Settings > Developer**. Add the key that signs commits to `~/.config/1Password/ssh/agent.toml`:

   ```toml
   [[ssh-keys]]
   vault = "<vault name>"
   item = "Git Signing"
   ```

4. To use 1Password keys for SSH logins too, add this to `~/.ssh/config`:

   ```text
   Host *
     IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
   ```

Settings and secrets for one machine go in `~/.zshrc.local`.

## Use

| command       | description                                                          |
| ------------- | -------------------------------------------------------------------- |
| `dot check`   | show what differs from the config                                    |
| `dot update`  | pull and apply, without raising versions                             |
| `dot upgrade` | raise the versions of everything. Commit the lock files after        |

To change the setup, edit `mise/config.toml` and run `mise bootstrap`. [AGENTS.md](AGENTS.md) has the details.

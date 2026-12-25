# Scripts, editors and agents don't read .zshrc, so this gives them the mise tools.
# The shims go last because they would slow down python3. .zshrc drops them.
path+=(~/.local/share/mise/shims)

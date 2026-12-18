-- Rex for Mac keeps fonts, colors and other appearance settings in the app,
-- not in this file. Run "Apply Dotfiles Settings" from the command palette,
-- or `rex do apply_dotfiles_settings` with Remote Control on, to match them to
-- ~/.config/ghostty/config. Running it again doesn't import the theme twice.

local theme = "zed-macos-classic-dark"

rex.action{
  name = "apply_dotfiles_settings",
  title = "Apply Dotfiles Settings",
  run = function()
    rex.client.queue("client.theme.import", {
      path = os.getenv("HOME") .. "/.config/ghostty/themes/" .. theme,
    })
    rex.client.queue("client.setting.interface.appearance.scheme", { value = "dark" })
    rex.client.queue("client.setting.themes.dark.palette", { value = theme })

    rex.client.queue("client.setting.terminal.typography.font", { value = "D2Coding" })
    rex.client.queue("client.setting.terminal.typography.size", { value = 13 })
    rex.client.queue("client.setting.terminal.cursor.style", { value = "block" })
    rex.client.queue("client.setting.terminal.cursor.blink", { value = "normal" })
    rex.client.queue("client.setting.interface.pane_padding.horizontal", { value = 14 })
    rex.client.queue("client.setting.interface.pane_padding.vertical", { value = 12 })
    rex.client.queue("client.setting.terminal.keyboard.option", { value = "sends_alt" })
    rex.client.queue("client.setting.terminal.selection.copy_on_select", { value = false })
  end,
}

local wezterm = require 'wezterm'
local config = wezterm.config_builder()

local isDarwin = os.getenv("HOME"):match("^/Users")

if isDarwin then
  config.default_prog = { '/run/current-system/sw/bin/fish', '-l' }
else
  -- Prevent Wezterm to automatically override SSH_AUTH_SOCK when it's set.
  -- As of March 2025, this configuration is available only in a nightly build.
  -- Therefore, unfortunatelly, this is not working, but just for preparation.
  local SSH_AUTH_SOCK = os.getenv 'SSH_AUTH_SOCK'
  if SSH_AUTH_SOCK ~= nil and SSH_AUTH_SOCK ~= '' then
    config.default_ssh_auth_sock = SSH_AUTH_SOCK
  end
end

config.font = wezterm.font_with_fallback {
  'HackGen35 Console NF',
  'Ricty Discord Nerd Font',
  'Ricty Discord',
}

config.use_ime = true

-- Look and feel
config.window_background_opacity = 0.95

config.window_frame = {
    inactive_titlebar_bg = "none",
    active_titlebar_bg = "none",
}

config.window_background_gradient = {
    colors = { "#000000" },
}

config.show_new_tab_button_in_tab_bar = false
config.show_close_tab_button_in_tabs = false

config.colors = {
    tab_bar = {
        inactive_tab_edge = "none",
    },
}

return config

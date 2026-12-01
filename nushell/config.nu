# config.nu
#
# Installed by:
# version = "0.117.0"
#
# This file is used to override default Nushell settings, define
# (or import) custom commands, or run any other startup tasks.
# See https://www.nushell.sh/book/configuration.html
#
# Nushell sets "sensible defaults" for most configuration settings, 
# so your `config.nu` only needs to override these defaults if desired.
#
# You can open this file in your default editor using:
#     config nu
#
# You can also pretty-print and page through the documentation for configuration
# options using:
#     config nu --doc | nu-highlight | less -R
#
use std/util "path add"
$env.config.buffer_editor = "nvim"
$env.BUN_INSTALL = "~/.bun"
$env.PNPM_HOME = "~/.local/share/pnpm/"
path add "~/.local/bin"
path add "~/.local/share/gem/ruby/3.4.0/bin"
path add "~/.spicetify"
path add "~/go/bin"
path add ($env.BUN_INSTALL | path join "bin")
path add ($env.PNPM_HOME | path join "bin")
path add "~/.pi/agent/bin"
source ~/.zoxide.nu
source functions.nu
source aliases.nu

$env.config = {
    show_banner: false # true or false to enable or disable the welcome banner at startup
    history: {
        file_format: "sqlite"
        isolation: true # Keep other live sessions' commands out of Up/Down history
    }
}

$env.config.keybindings ++= [
    {
        name: sesh_sessions
        modifier: control
        keycode: char_f
        mode: [emacs vi_normal vi_insert]
        event: {send: executehostcommand, cmd: "ss"}
    }
]

source $"($nu.cache-dir)/carapace.nu"

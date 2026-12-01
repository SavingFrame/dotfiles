set -gx PAGER less
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx TF_PLUGIN_CACHE_DIR $HOME/.terraform.d/plugin-cache
alias ls='grc --colour=auto ls --color=always'
fish_add_path $HOME/.local/bin
fish_add_path $HOME/.local/share/gem/ruby/3.4.0/bin
fish_add_path $HOME/.spicetify
fish_add_path $HOME/go/bin
alias cd z

# Keep the restic FUSE mount out of zoxide's directory history.
set -gx _ZO_EXCLUDE_DIRS "$HOME:$HOME/restic-backup:$HOME/restic-backup/*"

if status is-interactive
    # starship init fish | source
    zoxide init fish | source
end

set -lx SHELL /usr/bin/fish

if test -f ~/.config/fish/secrets.fish
    source ~/.config/fish/secrets.fish
end

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

# pnpm
set -gx PNPM_HOME "/home/archie/.local/share/pnpm"
fish_add_path $PNPM_HOME/bin
# pnpm end

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/archie/google-cloud-sdk/path.fish.inc' ]; . '/home/archie/google-cloud-sdk/path.fish.inc'; end

# Pi
fish_add_path "/home/archie/.pi/agent/bin"

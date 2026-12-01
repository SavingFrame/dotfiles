# Open a folder in the default file manager.
def fm [...paths: glob] {
    if ($paths | is-empty) {
        ^xdg-open .
    } else {
        ^xdg-open ...$paths
    }
}

# Pick a sesh session, using a popup inside tmux.
def sesh-sessions [] {
    let in_tmux = ($env.TMUX? != null)
    let picker = if $in_tmux { "fzf-tmux" } else { "fzf" }
    let layout = if $in_tmux {
        ["-p" "55%,60%" "--bind" "tab:down,btab:up"]
    } else {
        ["--height" "40%" "--layout=reverse" "--bind" "tab:top,btab:up"]
    }
    let session = (try {
        ^sesh list --icons | ^$picker ...$layout ...[
            "--with-shell=sh -c"
            "--no-sort" "--ansi" "--border-label" " sesh " "--prompt" "⚡  "
            "--header" "  ^a all ^t tmux ^g configs ^x zoxide ^d tmux kill ^f find"
            "--bind" "ctrl-a:change-prompt(⚡  )+reload(sesh list --icons)"
            "--bind" "ctrl-t:change-prompt(🪟  )+reload(sesh list -t --icons)"
            "--bind" "ctrl-g:change-prompt(⚙️  )+reload(sesh list -c --icons)"
            "--bind" "ctrl-x:change-prompt(📁  )+reload(sesh list -z --icons)"
            "--bind" "ctrl-f:change-prompt(🔎  )+reload(fd -H -d 2 -t d -E .Trash -E .trash . ~)"
            "--bind" "ctrl-d:execute(tmux kill-session -t {2..})+change-prompt(⚡  )+reload(sesh list --icons)"
        ] | lines | get -o 0
    })
    if not ($session | is-empty) {
        ^sesh connect $session
    }
}

# Run Yazi and follow its last directory when it exits.
def --env --wrapped y [...args: string] {
    let tmp = (^mktemp -t "yazi-cwd.XXXXXX" | str trim)
    let cwd = (try {
        ^yazi ...$args $"--cwd-file=($tmp)"
        open --raw $tmp | decode utf-8 | split row (char nul) | first
    } catch {|err|
        rm -f -- $tmp
        error make {msg: "Yazi did not finish normally", inner: [$err]}
    })
    rm -f -- $tmp
    if not ($cwd | is-empty) and $cwd != $env.PWD {
        cd $cwd
    }
}

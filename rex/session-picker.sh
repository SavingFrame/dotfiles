#!/usr/bin/env bash
set -euo pipefail

# Hidden JSON payload, followed by the label displayed in fzf.
list() {
  local mode=${1:-all} active
  active=$(rex api call session.list | jq '.sessions // []')
  if [[ $mode == all || $mode == sessions ]]; then
    jq -r --arg home "$HOME" --arg current "${REX_PICKER_CURRENT:-}" '
      def display: if . == $home then "~" elif startswith($home + "/") then "~" + .[($home | length):] else . end | gsub("[[:cntrl:]]"; " ");
      ([.[] | select(.session_id == $current)] + [.[] | select(.session_id != $current)])[] |
      (["session", .session_id] | tojson) + "\t\u001b[33m\u001b[0m  " + (.label | display) +
      (if .session_id == $current then "  \u001b[90m(current)\u001b[0m" else "" end)
    ' <<<"$active"
  fi
  if [[ $mode == all || $mode == history || $mode == find ]]; then
    if [[ $mode == find ]]; then
      printf '%s\n' "$HOME"
      fd --hidden --absolute-path --max-depth 2 --type d --exclude .git --exclude .trash . "$HOME"
    else
      zoxide query --list || true
    fi |
      while IFS= read -r path; do
        [[ -d $path ]] && printf '%s\n' "$path" || true
      done |
      jq -Rr --arg home "$HOME" --arg mode "$mode" --argjson active "$active" '
        def display: if . == $home then "~" elif startswith($home + "/") then "~" + .[($home | length):] else . end | gsub("[[:cntrl:]]"; " ");
        (if . == "/" then . else rtrimstr("/") end) | select(length > 0) | . as $path |
        ([$active[] | select(.label == $path)][0]) as $session |
        if $session then
          if $mode == "all" then empty
          else (["session", $session.session_id] | tojson) + "\t\u001b[33m\u001b[0m  " + ($path | display) end
        else (["directory", $path] | tojson) + "\t\u001b[36m\u001b[0m  " + ($path | display) end
      '
  fi
}

if [[ ${1:-} == list ]]; then
  list "${2:-all}"
  exit
fi

client=${1:?Missing Rex client ID}
# Inherited by fzf's list reloads, without storing anything on disk.
export REX_PICKER_CURRENT=${2:-}
# fzf reload commands run through Bash, independently of the user's login shell.
export SHELL=/bin/bash
unset FZF_DEFAULT_OPTS FZF_DEFAULT_OPTS_FILE
printf -v reload '%q list' "${BASH_SOURCE[0]}"

if selection=$(list all | fzf \
  --ansi --no-sort --layout=default --border=rounded --border-label=' rex · all ' \
  --delimiter=$'\t' --with-nth=2.. --prompt='❯ ' --ghost='Search sessions and folders…' \
  --info=inline-right --padding=0,1 --highlight-line --pointer='›' --gutter=' ' \
  --cycle --scroll-off=3 --color='pointer:blue,prompt:blue,hl:cyan,hl+:cyan,border:bright-black' \
  --header='^A all  ^T sessions  ^X history  ^F folders' \
  --footer='Enter open / switch · Tab ↓ · Shift-Tab ↑ · Esc cancel' \
  --bind='tab:down,btab:up' \
  --bind="ctrl-a:change-border-label( rex · all )+reload($reload all)" \
  --bind="ctrl-t:change-border-label( rex · sessions )+reload($reload sessions)" \
  --bind="ctrl-x:change-border-label( rex · history )+reload($reload history)" \
  --bind="ctrl-f:change-border-label( rex · folders )+reload($reload find)"); then
  :
else
  status=$?
  [[ $status == 1 || $status == 130 ]] && exit 0
  exit "$status"
fi

# Keep an API error visible instead of immediately closing the popup.
trap 'printf "\nPicker failed. If switching was refused, enable Remote Control in Rex settings.\n" >&2; read -r -p "Press Enter to close." </dev/tty || true' ERR
payload=${selection%%$'\t'*}
kind=$(jq -r '.[0]' <<<"$payload")
value=$(jq -r '.[1]' <<<"$payload")

if [[ $kind == session ]]; then
  session=$value
else
  path=$(realpath -e -- "$value")
  # Full canonical paths distinguish folders and let us reuse sessions without state.
  session=$(rex api call session.list |
    jq -r --arg path "$path" '[.sessions[]? | select(.label == $path)][0].session_id // empty')
  if [[ -z $session ]]; then
    if (( ${#path} > 128 )); then
      printf 'Folder path exceeds Rex’s 128-character session-label limit.\n' >&2
      false
    fi
    session=$(rex new "$path" --cwd "$path" --json | jq -er '.session_id')
  fi
  zoxide add "$path" || true
fi

rex -C "$client" do session.select "session_id=$session" >/dev/null

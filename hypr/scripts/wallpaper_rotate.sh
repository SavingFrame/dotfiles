#!/usr/bin/env bash

interval=300
wallpaper_script="$HOME/.config/hypr/scripts/wallpaper_awww.sh"

# Allow one rotator per Wayland session without killing other processes.
exec 9>"${XDG_RUNTIME_DIR:?}/borderline-wallpaper-${WAYLAND_DISPLAY:?}.lock" || exit 1
flock -n 9 || exit 0

if [[ ! -x "$wallpaper_script" ]]; then
    printf 'Wallpaper script not executable: %s\n' "$wallpaper_script" >&2
    exit 1
fi

# Hyprland launches the daemon separately; wait for its socket.
for ((attempt = 0; attempt < 50; attempt++)); do
    if awww query >/dev/null 2>&1; then
        break
    fi
    sleep 0.2
done
if (( attempt == 50 )); then
    printf 'awww-daemon did not become ready.\n' >&2
    exit 1
fi

mode=init
while true; do
    started=$SECONDS
    "$wallpaper_script" "$mode" || printf 'Could not apply wallpaper; retrying at the next rotation.\n' >&2
    mode=random
    elapsed=$((SECONDS - started))
    sleep "$((elapsed < interval ? interval - elapsed : 0))"
done

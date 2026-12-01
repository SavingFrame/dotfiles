#!/bin/bash

# Cache file for holding the current wallpaper
cache_file="$HOME/.cache/current_wallpaper"
blurred="$HOME/.cache/blurred_wallpaper.png"
square="$HOME/.cache/square_wallpaper.png"
rasi_file="$HOME/.cache/current_wallpaper.rasi"

WALLPAPER_ENGINE="${WALLPAPER_ENGINE:-awww}"

wallpaper_dir="${WALLPAPER_DIR:-$HOME/aesthetic-wallpapers/images}"
mode="${1:-random}"

if [[ -r "$cache_file" ]]; then
    IFS= read -r current_wallpaper < "$cache_file"
fi

random_wallpaper() {
    [[ -d "$wallpaper_dir" ]] || return 1
    local -a image_types=( \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) )

    if [[ -f "$current_wallpaper" ]] && IFS= read -r -d '' wallpaper < <(
        find "$wallpaper_dir" -type f "${image_types[@]}" ! -samefile "$current_wallpaper" -print0 | shuf -z -n 1
    ); then
        return 0
    fi

    IFS= read -r -d '' wallpaper < <(
        find "$wallpaper_dir" -type f "${image_types[@]}" -print0 | shuf -z -n 1
    )
}

if [[ -f "$mode" ]]; then
    wallpaper="$mode"
else
case "$mode" in

    init)
        wallpaper="$current_wallpaper"
        if [[ ! -f "$wallpaper" ]]; then
            random_wallpaper
        fi
    ;;

    # Select wallpaper with rofi
    "select")
        sleep 0.2
        selected=$(find "$wallpaper_dir/" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) \
            | awk -v prefix="$wallpaper_dir/" 'index($0, prefix) == 1 { print substr($0, length(prefix) + 1) }' \
            | sort -V \
            | while read -r rfile
        do
            printf '%s\x00icon\x1f%s/%s\n' "$rfile" "$wallpaper_dir" "$rfile"
        done | rofi -dmenu -i -replace -config ~/dotfiles/config/rofi/config-wallpaper.rasi)
        if [ ! "$selected" ]; then
            echo "No wallpaper selected"
            exit
        fi
        wallpaper="$wallpaper_dir/$selected"
    ;;

    random)
        random_wallpaper
    ;;
    *)
        printf 'Usage: %s [init|select|random|image-path]\n' "$0" >&2
        exit 1
    ;;
esac
fi

if [[ ! -f "$wallpaper" ]]; then
    printf 'No wallpaper found in %s\n' "$wallpaper_dir" >&2
    exit 1
fi

wallpaper=$(realpath -- "$wallpaper") || exit 1
mkdir -p "$HOME/.cache" || exit 1
printf ':: Wallpaper: %s\n' "$wallpaper"

# -----------------------------------------------------
# Set the new wallpaper
# -----------------------------------------------------
# Random transition type for awww
transition_types=("simple" "fade" "left" "right" "top" "bottom" "wipe" "wave" "grow" "center" "outer")
transition_type="${transition_types[$RANDOM % ${#transition_types[@]}]}"

if [ "$WALLPAPER_ENGINE" == "awww" ] ;then
    # awww
    echo ":: Using awww with transition: $transition_type"
    awww img "$wallpaper" \
        --transition-bezier .43,1.19,1,.4 \
        --transition-fps=60 \
        --transition-type=$transition_type \
        --transition-duration=0.7 \
        --transition-pos "$( hyprctl cursorpos )" || exit 1
elif [ "$WALLPAPER_ENGINE" == "hyprpaper" ] ;then
    # hyprpaper
    echo ":: Using hyprpaper"
    killall hyprpaper
    cat > "$HOME/dotfiles/config/hypr/hyprpaper.conf" <<EOF
# Preload Wallpapers
preload = $wallpaper

# Set Wallpapers
wallpaper = ,$wallpaper

# Disable Splash
splash = false
EOF
    hyprpaper &
else
    echo ":: Wallpaper Engine disabled"
fi

printf '%s\n' "$wallpaper" > "$cache_file"

if ! command -v magick >/dev/null; then
    printf 'Install ImageMagick to generate Hyprlock wallpaper images.\n' >&2
    exit 0
fi

# -----------------------------------------------------
# Create blurred and square wallpapers
# -----------------------------------------------------

# Generate hash for caching
wallpaper_hash=$(md5sum "$wallpaper" | cut -d' ' -f1)
cached_blur="$HOME/.cache/wallpaper_blur_${wallpaper_hash}.png"
cached_square="$HOME/.cache/wallpaper_square_${wallpaper_hash}.png"

# Stage both images so a failed conversion leaves the existing lock images intact.
tmp_dir=$(mktemp -d "$HOME/.cache/wallpaper.XXXXXX") || exit 1
trap 'rm -rf -- "$tmp_dir"' EXIT
if [[ -s "$cached_blur" && -s "$cached_square" ]]; then
    cp "$cached_blur" "$tmp_dir/blurred.png" &&
        cp "$cached_square" "$tmp_dir/square.png" || exit 1
else
    magick "$wallpaper" -filter box -resize 75% -blur 50x30 "$tmp_dir/blurred.png" &&
        magick "$wallpaper" -gravity Center -extent 1:1 "$tmp_dir/square.png" || exit 1
    cp "$tmp_dir/blurred.png" "$cached_blur" &&
        cp "$tmp_dir/square.png" "$cached_square" || exit 1
fi

mv "$tmp_dir/blurred.png" "$blurred" && mv "$tmp_dir/square.png" "$square" || exit 1
printf '* { current-image: url("%s", height); }\n' "$blurred" > "$rasi_file"

# -----------------------------------------------------
# Set SDDM wallpaper (async - runs in background)
# -----------------------------------------------------
# if [ "$1" == "init" ] ;then
#     echo ":: Skipping SDDM wallpaper update on init"
# else
#     {
#         echo ":: Setting SDDM wallpaper (background)"
#
#         # Create SDDM config directory if it doesn't exist
#         if [ ! -d /etc/sddm.conf.d/ ]; then
#             sudo mkdir -p /etc/sddm.conf.d 2>/dev/null
#         fi
#
#         # Copy SDDM config
#         sudo cp "$HOME/dotfiles/config/sddm/sddm.conf" /etc/sddm.conf.d/ 2>/dev/null
#
#         # Get file extension
#         extension="${wallpaper##*.}"
#
#         # Copy current wallpaper to SDDM theme
#         sudo cp "$wallpaper" /usr/share/sddm/themes/silent/Backgrounds/current_wallpaper.$extension 2>/dev/null
#
#         # Update theme.conf
#         sudo cp "$HOME/dotfiles/config/sddm/theme.conf" /usr/share/sddm/themes/silent/ 2>/dev/null
#         sudo sed -i 's/CURRENTWALLPAPER/'"current_wallpaper.$extension"'/' /usr/share/sddm/themes/silent/theme.conf 2>/dev/null
#
#         echo ":: SDDM wallpaper updated"
#     } &
#     disown
# fi

echo "DONE!"

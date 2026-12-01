#!/usr/bin/env bash

## Author : Aditya Shakya (adi1090x)
## Github : @adi1090x
#
## Rofi   : Power Menu
#
## Available Styles
#
## style-1   style-2   style-3   style-4   style-5

# Current Theme
dir="$HOME/.config/rofi/powermenu/type-4"
theme='style-5'

# CMDs
uptime=$(uptime -p)
uptime=${uptime#up }

# Same order as the Noctalia session menu.
actions=(lock logout suspend reboot shutdown)
icons=('' '' '' '' '')

# Rofi CMD
rofi_cmd() {
	rofi -dmenu -no-custom -markup-rows -format i \
		-kb-custom-1 '1' -kb-custom-2 '2' -kb-custom-3 '3' \
		-kb-custom-4 '4' -kb-custom-5 '5' \
		-p "Goodbye ${USER}" \
		-mesg "Uptime: $uptime" \
		-theme "$dir/$theme.rasi"
}

# Number each tile without replacing its Feather glyph.
menu_rows() {
	local i
	for i in "${!icons[@]}"; do
		printf '<span font_desc="Sans Bold 14">%d</span> %s\n' "$((i + 1))" "${icons[i]}"
	done
}

# Execute the selected action immediately.
run_cmd() {
	if [[ $1 == '--shutdown' ]]; then
		systemctl poweroff
	elif [[ $1 == '--reboot' ]]; then
		systemctl reboot
	elif [[ $1 == '--suspend' ]]; then
		systemctl suspend
	elif [[ $1 == '--logout' ]]; then
		if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" || "$DESKTOP_SESSION" == 'hyprland' ]]; then
			hyprctl dispatch 'hl.dsp.exit()'
		elif [[ "$DESKTOP_SESSION" == 'openbox' ]]; then
			openbox --exit
		elif [[ "$DESKTOP_SESSION" == 'bspwm' ]]; then
			bspc quit
		elif [[ "$DESKTOP_SESSION" == 'i3' ]]; then
			i3-msg exit
		elif [[ "$DESKTOP_SESSION" == 'plasma' ]]; then
			qdbus org.kde.ksmserver /KSMServer logout 0 0 0
		fi
	fi
}

# A click or Enter prints the row index. Custom keybindings exit with 10–14.
status=0
index=$(menu_rows | rofi_cmd) || status=$?
case $status in
	0) [[ $index =~ ^[0-4]$ ]] || exit 0 ;;
	10|11|12|13|14) index=$((status - 10)) ;;
	*) exit 0 ;;
esac

case ${actions[index]} in
    shutdown)
		run_cmd --shutdown
        ;;
    reboot)
		run_cmd --reboot
        ;;
    lock)
		if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" || "$DESKTOP_SESSION" == 'hyprland' ]]; then
			loginctl lock-session
		elif [[ -x '/usr/bin/betterlockscreen' ]]; then
			betterlockscreen -l
		elif [[ -x '/usr/bin/i3lock' ]]; then
			i3lock
		elif [[ -x '/usr/bin/hyprlock' ]]; then
			hyprlock
		fi
        ;;
    suspend)
		run_cmd --suspend
        ;;
    logout)
		run_cmd --logout
        ;;
esac

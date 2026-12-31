#!/usr/bin/env bash

set -uo pipefail

usage="usage: apply-toolkit.sh THEME|active [RADIUS FONT]"
theme=${1:?$usage}
config="$HOME/.config/hypr/hyprtoolkit.conf"

if [ "$theme" = active ]; then
	theme=$(sed -n 's|.*/themes/\([^/]*\)/hyprland\.lua.*|\1|p' "$HOME/.config/hypr/theme.lua" | head -n1)
fi
palette="$HOME/.config/themes/$theme/quickshell.js"
[ -f "$palette" ] || exit 1

pal() { sed -n "s/^const $1 = \"\(.*\)\"$/\1/p" "$palette" | grep -o '[0-9a-fA-F]\{6\}$'; }
saved() { sed -n "s/^$1 = //p" "$config" 2>/dev/null; }

radius=${2:-$(saved rounding_small)}
font=${3:-$(saved font_family)}

new=$(mktemp "$config.XXXXXX") || exit 1
cat >"$new" <<CONF
background = 0xff$(pal bg)
base = 0xff$(pal surfaceContainerHigh)
alternate_base = 0xff$(pal outlineVariant)
text = 0xff$(pal textPrimary)
bright_text = 0xff$(pal textPrimary)
link_text = 0xff$(pal accent)
accent = 0xff$(pal accent)
accent_secondary = 0xff$(pal accent)
rounding_large = ${radius:-13}
rounding_small = ${radius:-13}
font_family = ${font:-OpenMono Kinky}
CONF
mv -f "$new" "$config"

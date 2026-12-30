#!/usr/bin/env bash

set -uo pipefail

theme_dir=${1:?usage: apply-gtk.sh THEME_DIR}

base=""
for candidate in \
	"$HOME/.local/share/nyxcraft/gtk-base" \
	"/etc/profiles/per-user/$USER/share/themes/adw-gtk3-dark" \
	"$HOME/.nix-profile/share/themes/adw-gtk3-dark" \
	"/run/current-system/sw/share/themes/adw-gtk3-dark"; do
	if [ -f "$candidate/gtk-3.0/gtk.css" ]; then
		base=$candidate
		break
	fi
done
[ -n "$base" ] || exit 1

themes_root="${XDG_DATA_HOME:-$HOME/.local/share}/themes"

theme=nyxcraft
# Open apps only reload a theme when its name changes, so they are moved to a
# copy for a moment. It is gone again before a theme switcher could list it.
copy=nyxcraft-reload

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/nyxcraft-gtk.lock"
flock 9

derived='@define-color dialog_bg_color @popover_bg_color;
@define-color dialog_fg_color @popover_fg_color;
@define-color headerbar_backdrop_color @headerbar_bg_color;
@define-color secondary_sidebar_bg_color @sidebar_bg_color;
@define-color secondary_sidebar_fg_color @sidebar_fg_color;
@define-color secondary_sidebar_backdrop_color @sidebar_backdrop_color;
@define-color secondary_sidebar_border_color @sidebar_border_color;
@define-color thumbnail_bg_color @card_bg_color;
@define-color thumbnail_fg_color @card_fg_color;'

write_atomic() {
	local dest=$1
	mkdir -p "$(dirname "$dest")"
	cat >"$dest.tmp" && mv "$dest.tmp" "$dest"
}

# The theme brings its own copy of adw-gtk3, so nothing else has to be installed.
rm -rf "${themes_root:?}/$copy"
for ver in 3 4; do
	colors="$theme_dir/gtk-$ver.css"
	[ -f "$colors" ] || continue
	dir="$themes_root/$copy/gtk-$ver.0"
	mkdir -p "$dir"
	cp -rL --no-preserve=mode "$base/gtk-$ver.0" "$dir/base"
	{
		printf '@import url("base/gtk.css");\n%s\n' "$derived"
		cat "$colors"
	} >"$dir/gtk.css"
done

[ -f "$themes_root/$copy/gtk-3.0/gtk.css" ] || exit 1

if [ -f "$theme_dir/gtk-4.css" ]; then
	{
		printf '%s\n' "$derived"
		cat "$theme_dir/gtk-4.css"
	} | write_atomic "$HOME/.config/gtk-4.0/gtk.css"
fi

rm -f "$HOME/.config/gtk-3.0/gtk.css"

dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"
use() { dconf write /org/gnome/desktop/interface/gtk-theme "'$1'"; }

use "$copy"
sleep 0.4
rm -rf "${themes_root:?}/$theme"
cp -r "$themes_root/$copy" "$themes_root/$theme"
use "$theme"
sleep 0.4
rm -rf "${themes_root:?}/$copy"

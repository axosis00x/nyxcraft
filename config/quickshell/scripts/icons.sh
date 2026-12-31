#!/bin/sh
# icons.sh NAME... : print "NAME<TAB>FILE" for each app icon found in the
# XDG data folders, preferring SVG, then the largest size. Symbolic icons and
# menu icons (actions, devices, ...) come from Papirus.
IFS=:
for dir in ${XDG_DATA_HOME:-$HOME/.local/share} ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
	papirus="$dir/icons/Papirus-Dark/16x16"
	[ -d "$papirus" ] || continue
	for name in "$@"; do
		case $name in
		*-symbolic) set_dir="$papirus/symbolic" ;;
		*) set_dir="$papirus" ;;
		esac
		for sub in actions devices status places mimetypes categories emblems; do
			[ -f "$set_dir/$sub/$name.svg" ] && printf '%s\t%s\n' "$name" "$set_dir/$sub/$name.svg" && break
		done
	done
	break
done
for dir in ${XDG_DATA_HOME:-$HOME/.local/share} ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
	for sub in icons/hicolor pixmaps; do
		[ -d "$dir/$sub" ] && find -L "$dir/$sub" -type f \( -name '*.svg' -o -name '*.png' \) 2>/dev/null
	done
done | NAMES=$(printf '%s\n' "$@") awk '
	BEGIN { n = split(ENVIRON["NAMES"], list, "\n"); for (i = 1; i <= n; i++) want[list[i]] = 1 }
	{
		name = $0; sub(/.*\//, "", name); ext = substr(name, length(name) - 2); name = substr(name, 1, length(name) - 4)
		if (!(name in want) || /-symbolic\./) next
		size = match($0, /\/[0-9]+x[0-9]+/) ? substr($0, RSTART + 1) + 0 : 1
		if (ext == "svg") size = 100000
		if (size > best[name]) { best[name] = size; file[name] = $0 }
	}
	END { for (name in file) print name "\t" file[name] }'

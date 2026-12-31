#!/usr/bin/env bash
# Lists the wallpapers in DIR with a small preview of each, tab-separated:
#   file PATH          every wallpaper, sorted
#   preview PATH FILE  its preview, if there is one already
#   listed             end of the list; previews made just now follow

set -uo pipefail

dir=${1:?usage: previews.sh DIR}
cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/previews/$(basename "$dir")"
mkdir -p "$cache"

make_preview() {
	local tmp
	tmp=$(mktemp "$3/.new-XXXXXX.jpg") || return 0
	# Without vips, or for a file it can't read, show the wallpaper itself.
	if vipsthumbnail "$1" --size 800x450 --smartcrop centre -o "${tmp}[Q=88,strip]" >/dev/null 2>&1 && [ -s "$tmp" ]; then
		mv -f "$tmp" "$2"
		printf 'preview\t%s\t%s\n' "$1" "$2"
	else
		rm -f "$tmp"
		printf 'preview\t%s\t%s\n' "$1" "$1"
	fi
}
export -f make_preview

declare -A keep=()
missing=()
while IFS=$'\t' read -r path changed; do
	# The time in the name makes an edited wallpaper get a new preview.
	preview="$cache/${path##*/}.${changed%.*}.jpg"
	keep[$preview]=1
	printf 'file\t%s\n' "$path"
	if [ -s "$preview" ]; then
		printf 'preview\t%s\t%s\n' "$path" "$preview"
	else
		missing+=("$path" "$preview" "$cache")
	fi
done < <(find -L "$dir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) -printf '%p\t%T@\n' 2>/dev/null | sort)
echo listed

# Previews of wallpapers that are gone or have changed.
for old in "$cache"/*.jpg; do
	[ -n "${keep[$old]:-}" ] || rm -f "$old"
done
# Left behind when this script was stopped halfway.
find "$cache" -name '.new-*' -mmin +5 -delete

[ "${#missing[@]}" -eq 0 ] ||
	printf '%s\0' "${missing[@]}" | nice xargs -0 -n 3 -P 3 bash -c 'make_preview "$@"' _

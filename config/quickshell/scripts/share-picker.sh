#!/usr/bin/env bash
# share-picker.sh [--allow-token] : the portal runs this when an app wants to share
# the screen (hypr/xdph.conf) and reads the choice from its output. The shell's
# SharePicker panel asks; without the shell, the portal's own picker does.

reply=$(mktemp -u "${XDG_RUNTIME_DIR:?}/share-picker.XXXXXX")
mkfifo -m 600 "$reply" || exec hyprland-share-picker "$@"
trap 'rm -f "$reply"' EXIT
exec 3<>"$reply"

shell() { timeout 3 qs ipc call sharepicker "$@" 2>/dev/null; }

remember=false
[ "${1-}" = --allow-token ] && remember=true

if [ "$(shell ask "$reply" "$XDPH_OUTPUT_SHARING_LIST" "$XDPH_WINDOW_SHARING_LIST" "$XDPH_WORKSPACE_SHARING_LIST_V3" "$remember")" != true ]; then
	rm -f "$reply"
	exec hyprland-share-picker "$@"
fi


until read -r -t 2 -u 3 choice; do
	[ "$(shell waiting "$reply")" = true ] && continue
	read -r -t 1 -u 3 choice || exit 1
	break
done

if [ "${choice#*/}" = region ]; then
	area=$(slurp -f 'region:%o@%X,%Y,%W,%H') || exit 1
	choice="${choice%%/*}/$area"
fi
[ -n "$choice" ] && printf '[SELECTION]%s\n' "$choice"

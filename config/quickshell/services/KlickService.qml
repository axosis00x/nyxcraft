import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root
    visible: false

    property var packs: ["default"]
    property string activePack: "default"

    Component.onCompleted: refresh()

    function refresh() {
        packList.running = true;
        activePackRead.running = true;
    }

    function apply(packName) {
        if (packs.indexOf(packName) === -1)
            return;
        activePack = packName;
        applyPack.exec(["klick", "--pack", packName]);
    }

    function displayName(packName) {
        if (typeof packName !== "string")
            return "";
        if (packName === "default")
            return "Default";
        return packName.replace(/[_-]+/g, " ").replace(/\b\w/g, letter => letter.toUpperCase());
    }

    Process {
        id: packList

        command: ["sh", "-c", "printf 'default\\n'; for d in \"$HOME/.config/klick/soundpacks\"/*/; do [ -d \"$d\" ] || continue; d=\"${d%/}\"; b=\"${d##*/}\"; [ \"$b\" = default ] && continue; printf '%s\\n' \"$b\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.packs = text.trim() === "" ? ["default"] : text.trim().split("\n");
            }
        }
    }

    Process {
        id: activePackRead
        command: ["sh", "-c", "cat \"$HOME/.config/klick/.active_pack\" 2>/dev/null || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                var name = text.trim();
                root.activePack = name === "" ? "default" : name;
            }
        }
    }

    Process {
        id: applyPack
    }
}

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
        applyPack.exec(["sg", "input", "-c", "klick --pack " + packName]);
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

        command: ["klick", "--list-packs"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.packs = text.trim() === "" ? ["default"] : text.trim().split("\n");
            }
        }
    }

    Process {
        id: activePackRead
        command: ["klick", "--show-pack"]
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

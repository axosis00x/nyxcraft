import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../lib/calculator.js" as Calculator
import "../../lib/highlight.js" as Highlight
import "../../theme" as Palette

PopupPanel {
    id: root

    property var serviceManager: null
    property var shaderService: null
    property var klickService: null
    property var widgetsService: null
    property var settingsWindow: null

    readonly property var commands: [
        {
            cmd: "shaders",
            label: "Shaders",
            icon: "blur_on",
            desc: "Change the screen shader"
        },
        {
            cmd: "sounds",
            label: "Sound Packs",
            icon: "keyboard",
            desc: "Change the klick sound pack"
        },
        {
            cmd: "widgets",
            label: "Widgets",
            icon: "widgets",
            desc: "Toggle desktop widgets"
        },
        {
            cmd: "settings",
            label: "Settings",
            icon: "settings",
            desc: "Open a settings page"
        }
    ]

    readonly property bool isCommandInput: query.startsWith("/")
    readonly property string commandRest: isCommandInput ? query.slice(1) : ""
    readonly property string commandWord: commandRest.split(/\s+/)[0].toLowerCase()
    readonly property string commandArg: commandRest.slice(commandWord.length).replace(/^\s+/, "")
    readonly property var matchedCommand: commands.find(c => c.cmd === commandWord) || null

    readonly property string mode: {
        if (!isCommandInput)
            return "apps";
        return matchedCommand ? matchedCommand.cmd : "commands";
    }

    readonly property string filterText: mode === "apps" ? query.trim() : (mode === "commands" ? commandWord : commandArg.trim())

    readonly property var commandItems: rank(commands, c => c.label, commandWord, c => c.cmd)

    readonly property var allShaders: shaderService ? shaderService.shaders : []
    readonly property var shaderItems: rank(allShaders, s => shaderService.displayName(s), commandArg.trim())

    readonly property var allPacks: klickService ? klickService.packs : []
    readonly property var packItems: rank(allPacks, p => klickService.displayName(p), commandArg.trim())

    readonly property var allWidgets: widgetsService ? widgetsService.widgets : []
    readonly property var widgetItems: rank(allWidgets, w => w.label, commandArg.trim())

    readonly property var allSettings: settingsWindow ? settingsWindow.categories.map(c => ({
                id: c.id,
                label: c.title,
                icon: c.icon,
                desc: settingsWindow.pageSummary(c.id)
            })) : []
    readonly property var settingsItems: rank(allSettings, c => c.label, commandArg.trim())

    property string listMode: "apps"

    readonly property var currentList: {
        switch (listMode) {
        case "apps":
            return displayApps;
        case "commands":
            return commandItems;
        case "shaders":
            return shaderItems;
        case "sounds":
            return packItems;
        case "widgets":
            return widgetItems;
        case "settings":
            return settingsItems;
        default:
            return [];
        }
    }

    readonly property string placeholderText: {
        switch (mode) {
        case "shaders":
            return "Search shaders…";
        case "sounds":
            return "Search sound packs…";
        case "widgets":
            return "Search widgets…";
        case "settings":
            return "Search settings…";
        case "commands":
            return "Type a command…";
        default:
            return "Search apps, calculate, or / for commands";
        }
    }

    readonly property string emptyStateText: {
        switch (mode) {
        case "commands":
            return "No matching commands";
        case "shaders":
            return allShaders.length === 0 ? "No shaders found" : "No results for '" + commandArg + "'";
        case "sounds":
            return allPacks.length === 0 ? "No sound packs found" : "No results for '" + commandArg + "'";
        case "widgets":
            return allWidgets.length === 0 ? "No widgets found" : "No results for '" + commandArg + "'";
        case "settings":
            return "No results for '" + commandArg + "'";
        default:
            return allApps.length === 0 ? "No applications found" : "No results for '" + query + "'";
        }
    }

    implicitWidth: Math.min(maxWidth - 32, Palette.Theme.listPanelWidth)
    implicitHeight: appList.visibleRows * appList.itemHeight + searchField.implicitHeight + 18

    onOpened: {
        searchField.text = "";
        filterApps();
        selected = 0;
        appList.rebuild();
        searchField.grab();
    }
    onAboutToClose: stopPreview()
    onVisibleChanged: if (!visible)
        stopPreview()

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        function setQuery(q: string): void {
            root.open();
            searchField.text = q;
        }
        function next(): void {
            appList.step(1);
        }
        function prev(): void {
            appList.step(-1);
        }
        function select(): void {
            root.activateIndex(root.selected);
        }
    }

    function stopPreview() {
        if (shaderService && shaderService.isPreviewing)
            shaderService.cancelPreview();
    }

    function isBoundary(t, i) {
        return i === 0 || /[\s\-_.\/]/.test(t[i - 1]);
    }

    function fuzzy(query, text) {
        var q = (query || "").toLowerCase();
        var t = (text || "").toLowerCase();
        if (q === "")
            return {
                score: 0,
                indices: []
            };
        if (t === "")
            return null;
        var at = t.indexOf(q);
        if (at !== -1) {
            var run = [];
            for (var k = 0; k < q.length; k++)
                run.push(at + k);
            var score = t === q ? 1000 : (at === 0 ? 800 : (isBoundary(t, at) ? 600 : 400 - Math.min(at, 100)));
            return {
                score: score,
                indices: run
            };
        }
        var indices = [];
        var total = 0;
        var from = 0;
        for (var qi = 0; qi < q.length; qi++) {
            var found = t.indexOf(q[qi], from);
            if (found === -1)
                return null;
            total += 10;
            if (indices.length > 0 && found === indices[indices.length - 1] + 1)
                total += 15;
            if (isBoundary(t, found))
                total += 20;
            total -= Math.min(found - from, 10);
            indices.push(found);
            from = found + 1;
        }
        if (total < q.length * 8)
            return null;
        return {
            score: Math.min(total, 300),
            indices: indices
        };
    }

    function rank(list, label, q, alt) {
        if (!q)
            return list.slice();
        var scored = [];
        list.forEach(item => {
            var m = fuzzy(q, label(item));
            var best = m ? m.score : -1;
            if (alt) {
                var a = fuzzy(q, alt(item));
                if (a && a.score > best)
                    best = a.score;
            }
            if (best >= 0)
                scored.push({
                    item: item,
                    score: best
                });
        });
        scored.sort((a, b) => b.score - a.score);
        return scored.map(r => r.item);
    }

    function highlight(text) {
        var match = filterText !== "" ? fuzzy(filterText, text) : null;
        return Highlight.mark(text, match ? match.indices : [], Palette.Theme.accent);
    }

    readonly property string query: searchField.text
    property alias selected: appList.selected
    property var allApps: []
    property var displayApps: []

    FileView {
        id: usageFile
        path: Quickshell.cachePath("launcher-usage.json")
        watchChanges: false
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }

    function launchCount(entry) {
        return (usage.counts && usage.counts[entry.id]) || 0;
    }

    function recordLaunch(entry) {
        var next = Object.assign({}, usage.counts);
        next[entry.id] = (next[entry.id] || 0) + 1;
        usage.counts = next;
        usageFile.writeAdapter();
    }

    function rebuildApps() {
        allApps = [...DesktopEntries.applications.values].filter(d => d && d.name && !d.noDisplay).sort((a, b) => a.name.localeCompare(b.name));
        filterApps();
    }

    function filterApps() {
        var q = query.trim();
        if (isCommandInput) {
            selected = 0;
            return;
        }
        if (q === "") {
            displayApps = allApps.slice().sort((a, b) => launchCount(b) - launchCount(a) || a.name.localeCompare(b.name));
        } else {
            var lower = q.toLowerCase();
            var scored = [];
            allApps.forEach(d => {
                var best = -1;
                var m = fuzzy(q, d.name);
                if (m)
                    best = m.score;
                m = fuzzy(q, d.genericName);
                if (m && m.score * 0.8 > best)
                    best = m.score * 0.8;

                if (best < 150 && ((d.keywords || []).join(" ").toLowerCase().indexOf(lower) !== -1 || (d.comment || "").toLowerCase().indexOf(lower) !== -1))
                    best = 150;
                if (best >= 0)
                    scored.push({
                        entry: d,
                        score: best + Math.min(launchCount(d), 20) * 4
                    });
            });
            scored.sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name));
            var found = scored.map(r => r.entry);
            var result = Calculator.evaluate(q);
            if (result !== "")
                found.unshift({
                    result: result,
                    name: "= " + result,
                    comment: "Enter to copy"
                });
            displayApps = found;
        }
        selected = 0;
    }

    onQueryChanged: {
        filterApps();
        if (mode === "shaders") {
            syncShaderSelection();
            updateShaderPreview();
        } else {
            selected = 0;
        }
        Qt.callLater(appList.rebuild);
    }

    function syncShaderSelection() {
        if (mode === "shaders" && shaderService && currentList === shaderItems && currentList.length > 0) {
            if (commandArg.trim() === "" && shaderService.activeShader) {
                var idx = currentList.indexOf(shaderService.activeShader);
                if (idx >= 0) {
                    selected = idx;
                    appList.positionViewAtIndex(selected, ListView.Contain);
                    return;
                }
            }
            if (selected < 0 || selected >= currentList.length) {
                selected = 0;
            }
            appList.positionViewAtIndex(selected, ListView.Contain);
        }
    }

    function updateShaderPreview() {
        if (mode === "shaders" && shaderService && currentList === shaderItems) {
            var list = currentList;
            if (list.length > 0 && selected >= 0 && selected < list.length) {
                shaderService.preview(list[selected]);
            } else if (list.length === 0 && shaderService.isPreviewing) {
                shaderService.cancelPreview();
            }
        }
    }

    onModeChanged: Qt.callLater(root.switchList)

    function switchList() {
        if (listMode === mode)
            return;
        listMode = "";
        appList.delegate = mode === "apps" ? appDelegate : commandDelegate;
        listMode = mode;
        if (mode === "shaders") {
            if (shaderService) {
                shaderService.refresh();
                syncShaderSelection();
                updateShaderPreview();
            }
        } else {
            stopPreview();
        }
        if (mode === "apps")
            filterApps();
    }

    onSelectedChanged: updateShaderPreview()

    onCurrentListChanged: {
        if (mode === "shaders") {
            syncShaderSelection();
            updateShaderPreview();
        }
    }

    Connections {
        target: root.shaderService
        function onActiveShaderChanged(): void {
            if (root.mode === "shaders" && root.shaderService && !root.shaderService.isPreviewing) {
                root.syncShaderSelection();
                root.updateShaderPreview();
            }
        }
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged(): void {
            root.rebuildApps();
        }
    }

    function launchApp(entry) {
        if (entry.result !== undefined) {
            Quickshell.execDetached(["wl-copy", "--", entry.result]);
            close();
            return;
        }
        recordLaunch(entry);
        var commandText = entry.command ? entry.command.join(" ").toLowerCase() : "";
        var entryName = (entry.name || "").toLowerCase();
        if (entryName === "uuctl" || commandText.indexOf("uuctl") !== -1) {
            close();
            if (serviceManager)
                serviceManager.open();
            return;
        }
        close();
        if (entry.runInTerminal && entry.command && entry.command.length > 0)
            terminalLaunch.exec(["kitty", "-e"].concat(entry.command));
        else
            entry.execute();
    }

    function commitCommand(command) {
        searchField.text = "/" + command.cmd + " ";
        searchField.cursorPosition = searchField.text.length;
    }

    function activateIndex(index) {
        var list = currentList;
        if (index < 0 || index >= list.length)
            return;
        switch (mode) {
        case "apps":
            launchApp(list[index]);
            return;
        case "commands":
            commitCommand(list[index]);
            return;
        case "shaders":
            shaderService.apply(list[index]);
            close();
            return;
        case "sounds":
            klickService.apply(list[index]);
            close();
            return;
        case "widgets":
            widgetsService.toggle(list[index].id);
            return;
        case "settings":
            close();
            if (settingsWindow)
                settingsWindow.openPage(list[index].id);
            return;
        }
    }

    function handleKey(event) {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Up:
            appList.step(1);
            break;
        case Qt.Key_Down:
            appList.step(-1);
            break;
        case Qt.Key_Tab:
            if (mode === "commands" && currentList.length > 0)
                commitCommand(currentList[selected]);
            else
                appList.step(1);
            break;
        case Qt.Key_Home:
            appList.moveTo(0);
            break;
        case Qt.Key_End:
            appList.moveTo(currentList.length - 1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            activateIndex(selected);
            break;
        case Qt.Key_Escape:
            if (query !== "")
                searchField.text = "";
            else
                close();
            break;
        default:
            event.accepted = false;
        }
    }

    component RowIcon: Item {
        property string iconSource: ""
        property string glyph: ""
        property bool active: false

        implicitWidth: 36
        implicitHeight: 36
        Layout.alignment: Qt.AlignVCenter

        IconImage {
            id: image
            anchors.centerIn: parent
            implicitSize: 32
            visible: parent.iconSource !== "" && status === Image.Ready
            source: parent.iconSource
            smooth: true
            mipmap: true
        }

        Rectangle {
            anchors.fill: parent
            visible: !image.visible
            radius: parent.active ? Palette.Theme.radiusMedium : width / 2
            color: parent.active ? Palette.Theme.accent : Palette.Theme.surfaceContainerHighest

            Behavior on radius {
                SpringMotion {}
            }
            Behavior on color {
                ColorMotion {}
            }

            Icon {
                anchors.centerIn: parent
                text: parent.parent.glyph !== "" ? parent.parent.glyph : "apps"
                color: parent.parent.active ? Palette.Theme.accentText : Palette.Theme.textSecondary
            }
        }
    }

    Component {
        id: appDelegate

        PickerRow {
            id: appRow

            required property var modelData

            readonly property bool calculation: modelData.result !== undefined

            title: calculation ? modelData.name : root.highlight(modelData.name)
            titleFormat: Text.StyledText
            subtitle: modelData.comment || modelData.genericName || ""

            RowIcon {
                iconSource: Icons.path(appRow.modelData.icon)
                glyph: appRow.calculation ? "calculate" : ""
                active: appRow.calculation
            }
        }
    }

    Component {
        id: commandDelegate

        PickerRow {
            id: commandRow

            required property var modelData

            readonly property bool isCommand: root.mode === "commands"
            readonly property bool isShader: root.mode === "shaders"
            readonly property bool isSound: root.mode === "sounds"
            readonly property bool isWidget: root.mode === "widgets"
            readonly property bool isSettings: root.mode === "settings"
            readonly property bool widgetEnabled: isWidget && root.widgetsService && modelData && modelData.id ? root.widgetsService.isEnabled(modelData.id) : false

            readonly property string rowIcon: isShader ? "blur_on" : (isSound ? "keyboard" : (modelData && modelData.icon ? modelData.icon : ""))
            readonly property string rowPrimary: isCommand ? (modelData && modelData.label ? modelData.label : "") : (isShader ? (root.shaderService && modelData ? root.shaderService.displayName(modelData) : "") : (isSound ? (root.klickService && modelData ? root.klickService.displayName(modelData) : "") : (modelData && modelData.label ? modelData.label : "")))
            readonly property string rowSecondary: isCommand ? "/" + modelData.cmd + "  ·  " + modelData.desc : (isSettings ? (modelData && modelData.desc ? modelData.desc : "") : (isShader ? (rowActive ? "Active" : (index === root.selected ? "Previewing" : "")) : (isSound && rowActive ? "Active" : "")))
            readonly property bool rowActive: isShader ? (root.shaderService && modelData ? modelData === root.shaderService.activeShader : false) : (isSound ? (root.klickService && modelData ? modelData === root.klickService.activePack : false) : widgetEnabled)

            title: root.highlight(rowPrimary)
            titleFormat: Text.StyledText
            subtitle: rowSecondary
            buttonSpace: isWidget ? 70 : 0

            RowIcon {
                glyph: commandRow.rowIcon
                active: commandRow.rowActive
            }

            trailing: [
                ToggleSwitch {
                    visible: commandRow.isWidget
                    checked: commandRow.widgetEnabled
                    onToggled: root.widgetsService.toggle(commandRow.modelData.id)
                },
                Icon {
                    visible: commandRow.isCommand
                    text: "keyboard_tab"
                    font.pixelSize: Palette.Theme.iconSizeSmall
                    color: Palette.Theme.textMuted
                    opacity: commandRow.selected ? 1 : 0

                    Behavior on opacity {
                        FadeMotion {}
                    }
                }
            ]
        }
    }

    Process {
        id: terminalLaunch
    }

    Component.onCompleted: rebuildApps()

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: 6

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            EmptyState {
                anchors.centerIn: parent
                visible: root.currentList.length === 0
                icon: "search_off"
                text: root.emptyStateText
            }

            PickerList {
                id: appList
                anchors.fill: parent
                animated: false
                items: root.currentList
                delegate: appDelegate
                onActivated: index => root.activateIndex(index)
            }
        }

        SearchField {
            id: searchField
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            icon: root.mode === "apps" ? "search" : (root.matchedCommand ? root.matchedCommand.icon : "keyboard_command_key")
            iconColor: root.mode === "apps" ? Palette.Theme.textMuted : Palette.Theme.accent
            placeholder: root.placeholderText
            onKeyPressed: event => root.handleKey(event)

            StyledText {
                visible: root.filterText !== "" && root.currentList.length > 0
                text: root.currentList.length
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeXs
                color: Palette.Theme.textMuted
            }

            IconButton {
                icon: "close"
                opacity: root.query !== "" ? 1 : 0
                visible: opacity > 0
                onClicked: {
                    searchField.text = "";
                    searchField.grab();
                }

                Behavior on opacity {
                    FadeMotion {}
                }
            }
        }
    }
}

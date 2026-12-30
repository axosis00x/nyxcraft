pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../lib/highlight.js" as Highlight
import "../../theme" as Palette

PickerPanel {
    id: root

    required property var service

    ipcTarget: "clipboard"
    icon: "content_paste_search"
    placeholder: "Search clipboard history"
    emptyIcon: query === "" ? "content_paste_off" : "search_off"
    emptyText: query === "" ? "Clipboard history is empty" : "No results for '" + query + "'"
    itemKey: "id"

    readonly property var allEntries: {
        var pinned = service.pins.map(p => ({
                    id: "pin:" + p.pid,
                    pid: p.pid,
                    text: p.text,
                    pinned: true
                }));
        var texts = {};
        pinned.forEach(p => texts[p.text] = true);
        return pinned.concat(service.entries.filter(e => !texts[e.text]));
    }
    items: {
        var q = query.trim().toLowerCase();
        if (q === "")
            return allEntries;
        var hits = [];
        allEntries.forEach((e, i) => {
            var t = e.text.toLowerCase();
            var at = t.indexOf(q);
            if (at === -1)
                return;
            var boost = at === 0 ? 2 : (/[\s\-_.\/:]/.test(t[at - 1]) ? 1 : 0);
            hits.push({
                e: e,
                rank: boost * 1000 - i
            });
        });
        hits.sort((a, b) => b.rank - a.rank);
        return hits.map(h => h.e);
    }

    onOpened: service.refresh()
    onPicked: index => {
        var e = items[index];
        e.pinned ? service.copyPin(e.pid) : service.copy(e.id);
        close();
    }
    onKeyPressed: event => {
        if (event.key === Qt.Key_Delete)
            remove(selected);
        else if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier))
            togglePin(selected);
        else
            return;
        event.accepted = true;
    }

    function remove(index) {
        var e = items[index];
        if (!e)
            return;
        e.pinned ? service.unpin(e.pid) : service.remove(e.id);
        selected = Math.max(0, Math.min(selected, items.length - 2));
    }
    function togglePin(index) {
        var e = items[index];
        if (e)
            e.pinned ? service.unpin(e.pid) : service.pin(e);
    }

    function isBinary(entry) {
        return /^\[\[\s*binary data/i.test(entry.text);
    }
    function isImage(entry) {
        return /^\[\[\s*binary data.*(png|jpe?g|webp|gif|bmp)/i.test(entry.text);
    }
    function isLink(entry) {
        return /^\s*(https?:\/\/|www\.)\S+\s*$/i.test(entry.text);
    }
    function colorOf(entry) {
        var m = entry.text.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i);
        return m ? m[0] : "";
    }
    function kindIcon(entry) {
        if (isImage(entry))
            return "image";
        if (isBinary(entry))
            return "draft";
        if (isLink(entry))
            return "link";
        if (colorOf(entry) !== "")
            return "palette";
        return /\n/.test(entry.text) ? "notes" : "content_paste";
    }
    function describe(entry) {
        var m = entry.text.match(/binary data\s+([\d.]+\s*\w+)\s+(\w+)(?:\s+(\d+x\d+))?/i);
        if (!m)
            return "Binary data";
        return [m[2].toUpperCase() + " image", m[3] ? m[3].replace("x", "×") : "", m[1]].filter(x => x).join("  ·  ");
    }
    // Second line: what kind of entry it is, and how long.
    function detail(entry) {
        if (isLink(entry))
            return "Link";
        if (colorOf(entry) !== "")
            return "Color";
        if (isBinary(entry))
            return "Image";
        var lines = entry.text.split("\n").length;
        return entry.text.length + " characters" + (lines > 1 ? "  ·  " + lines + " lines" : "");
    }
    // One line of the text, starting near the match, with the match marked.
    function preview(text) {
        var flat = text.replace(/\s+/g, " ").trim();
        var q = query.trim();
        var at = q === "" ? -1 : flat.toLowerCase().indexOf(q.toLowerCase());
        var start = at > 40 ? at - 20 : 0;
        var marked = at === -1 ? [] : Highlight.range(at - start, q.length);
        return (start > 0 ? "…" : "") + Highlight.mark(flat.slice(start), marked, Palette.Theme.accent);
    }

    row: PickerRow {
        id: row

        required property var modelData
        readonly property bool image: root.isImage(modelData)
        readonly property bool binary: root.isBinary(modelData)
        readonly property string swatch: root.colorOf(modelData)

        title: binary ? root.describe(modelData) : root.preview(modelData.text)
        titleFormat: binary ? Text.PlainText : Text.StyledText
        subtitle: (modelData.pinned ? "Pinned  ·  " : "") + root.detail(modelData)
        subtitleColor: modelData.pinned ? Palette.Theme.accent : Palette.Theme.textMuted
        buttonSpace: 80

        Rectangle {
            Layout.preferredWidth: row.image ? 56 : 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            radius: row.image ? Palette.Theme.radiusSmall : 18
            color: row.swatch !== "" ? row.swatch : (row.selected ? Palette.Theme.accent : Palette.Theme.surfaceContainerHighest)
            clip: true

            Behavior on color {
                ColorMotion {}
            }

            Image {
                id: thumb
                anchors.fill: parent
                visible: row.image && status === Image.Ready
                source: !row.image ? "" : "file://" + (row.modelData.pinned ? root.service.pinPath(row.modelData.pid) : root.service.previewPath(row.modelData.id)) + "?" + root.service.previewsReady
                sourceSize.width: 112
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            Icon {
                anchors.centerIn: parent
                visible: row.swatch === "" && !thumb.visible
                text: root.kindIcon(row.modelData)
                color: row.selected ? Palette.Theme.accentText : Palette.Theme.textSecondary
                font.pixelSize: Palette.Theme.iconSizeSmall
            }
        }

        trailing: [
            IconButton {
                icon: "push_pin"
                iconColor: row.modelData.pinned ? Palette.Theme.accent : Palette.Theme.textSecondary
                opacity: row.modelData.pinned || row.selected ? 1 : 0
                visible: opacity > 0.01
                onClicked: root.togglePin(row.index)

                Behavior on opacity {
                    FadeMotion {}
                }
            },
            IconButton {
                icon: "delete_outline"
                opacity: row.selected ? 1 : 0
                visible: opacity > 0.01
                onClicked: root.remove(row.index)

                Behavior on opacity {
                    FadeMotion {}
                }
            }
        ]
    }

    StyledText {
        text: root.items.length
        visible: root.items.length > 0
        color: Palette.Theme.textMuted
        font.family: Palette.Theme.fontMono
        font.pixelSize: Palette.Theme.fontSizeXs
    }

    IconButton {
        icon: root.query !== "" ? "close" : "delete_outline"
        onClicked: {
            if (root.query === "")
                root.service.clear();
            root.clearSearch();
        }
    }
}

import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../components/material"
import "../controlcenter"
import "../dock"
import "../panels"
import "../../services"
import "../../theme" as Palette

PanelWindow {
    id: root

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusiveZone: -1
    color: "transparent"
    mask: Region {
        Region {
            width: root.active ? root.width : 0
            height: root.active ? root.height : 0
            intersection: Intersection.Combine
        }
        Region {
            item: root.dockShown ? bottomStage : null
            intersection: Intersection.Combine
        }
        Region {
            item: root.dockAutoHidden ? dockTrigger : null
            intersection: Intersection.Combine
        }
        Region {
            item: dockPopups.menuVisible ? dockPopups.menuRect : null
            intersection: Intersection.Combine
        }

        Region {
            item: root.peekPanel ? topStage : null
            intersection: Intersection.Combine
        }
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-center-overlay"
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property bool dockSeeThrough: dockBlurWanted && dockOnStage
    readonly property bool dockOnStage: bottomStage.sized === dockItem
    readonly property bool dockBlurWanted: Palette.Theme.dockBlur && Palette.Theme.dockOpacity > 0 && Palette.Theme.dockOpacity < 1

    BackgroundEffect.blurRegion: Palette.Theme.panelBlur || dockSeeThrough ? stageBlur : null

    readonly property Region stageBlur: Region {
        Region {
            item: Palette.Theme.panelBlur && topStage.opacity > 0 ? topStage.slab : null
            radius: topStage.slabRadius
        }
        Region {
            item: bottomStage.opacity > 0 && (root.dockOnStage ? root.dockSeeThrough : Palette.Theme.panelBlur) ? bottomStage.slab : null
            radius: bottomStage.slabRadius
        }
    }

    property var bar: null
    property var notificationCenter: null
    property var idleService: null
    required property var levelsService
    property var barLayout: null
    property var widgetsService: null
    property var settingsWindow: null
    readonly property bool verticalBar: barLayout ? barLayout.vertical : false
    readonly property bool active: (activeTopPanel !== null) || (activeBottomPanel !== null)

    readonly property int closeDuration: (Palette.Theme.motionFast + Palette.Theme.motionDefault) / 2

    readonly property var peekPanel: activeTopPanel !== null ? null : (notificationPopup.wanted ? notificationPopup : (liveActivity.wanted && !fullscreenActive ? liveActivity : null))

    // Every panel, by the stage it opens on. A new panel only has to be created
    // in its Notch and listed here.
    readonly property var topPanels: [controlCenterItem, powerMenuItem, toolMenuItem, mediaPanelItem, polkitItem, sharePickerItem]
    readonly property var bottomPanels: [launcherItem, themePickerItem, clipboardItem, serviceManagerItem, calendarPickerItem, barLayoutPickerItem, wallpaperPickerItem]

    property var currentTargetPanel: null

    readonly property var activeTopPanel: currentTargetPanel && currentTargetPanel.visible && topPanels.includes(currentTargetPanel) ? currentTargetPanel : null
    readonly property var activeBottomPanel: currentTargetPanel && currentTargetPanel.visible && bottomPanels.includes(currentTargetPanel) ? currentTargetPanel : null

    property bool dockRevealed: false
    readonly property bool dockCanShow: dockItem.wanted && activeBottomPanel === null
    readonly property bool dockShown: dockCanShow && (!Palette.Theme.dockAutoHide || !dockItem.workspaceBusy || dockRevealed)
    readonly property bool dockAutoHidden: dockCanShow && !dockShown
    readonly property bool dockPointerInside: dockTrigger.hovered || dockItem.holdOpen

    onDockPointerInsideChanged: {
        if (dockPointerInside) {
            dockHideTimer.stop();
            dockRevealed = true;
        } else {
            dockHideTimer.restart();
        }
    }

    Timer {
        id: dockHideTimer
        interval: 450
        onTriggered: root.dockRevealed = false
    }

    Item {
        id: dockTrigger

        readonly property bool hovered: triggerHover.hovered

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(360, dockItem.implicitWidth + 120)
        height: 6

        HoverHandler {
            id: triggerHover
        }
    }

    property alias launcher: launcherItem
    property alias controlCenter: controlCenterItem
    property alias powerMenu: powerMenuItem
    property alias mediaPanel: mediaPanelItem
    property alias toolMenu: toolMenuItem
    property alias themes: themeService

    function presentOnly(panel) {
        currentTargetPanel = panel;
        topPanels.concat(bottomPanels).forEach(other => {
            if (other !== panel && other.visible)
                other.close();
        });
    }

    function closeActive() {
        const panel = activeTopPanel || activeBottomPanel;
        if (panel)
            panel.close();
    }

    ThemeService {
        id: themeService
    }

    ShaderService {
        id: shaderService
    }

    KlickService {
        id: klickService
    }

    ClipboardService {
        id: clipboardService
    }

    MouseArea {
        anchors.fill: parent
        visible: root.active
        onClicked: root.closeActive()
    }

    readonly property real barSlabWidth: bar ? (bar.centerCapsuleSlabWidth || 120) : 120
    readonly property bool island: barLayout ? barLayout.island : false

    readonly property real barSlabHeight: root.verticalBar ? 0 : (bar ? bar.height - (root.island ? bar.islandGap : Palette.Theme.screenFrameBorder) : 34)

    readonly property bool fullscreenActive: ToplevelManager.activeToplevel ? ToplevelManager.activeToplevel.fullscreen : false
    readonly property bool framed: barLayout ? (barLayout.loaded && !root.island && !fullscreenActive) : false
    property real frameInset: framed ? Palette.Theme.screenFrameBorder : 0
    property real topFrameInset: framed ? Palette.Theme.screenFrameBorder : 0
    Behavior on topFrameInset {
        FadeMotion {}
    }
    Behavior on frameInset {
        FadeMotion {}
    }

    readonly property color stageColor: Palette.Theme.panelSurface
    readonly property real stageTint: 0
    readonly property real stageWing: framed ? Palette.Theme.screenFrameRadius : 9

    Notch {
        id: topStage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: root.topFrameInset
        bottomAligned: false
        island: root.island
        islandGap: bar ? bar.islandGap : 4
        wingSize: root.stageWing

        slabRadius: sized === null || sized === liveActivity ? (root.bar ? root.bar.capsuleRadius : Palette.Theme.radiusSmall) : Palette.Theme.radiusLarge
        color: root.stageColor
        tintOpacity: root.stageTint

        Behavior on slabRadius {
            SpringMotion {
                easing.type: topStage.shrinking ? Easing.OutCubic : Easing.OutBack
                duration: topStage.shrinking ? root.closeDuration : Palette.Theme.motionDefault
            }
        }
        Behavior on color {
            ColorMotion {}
        }

        readonly property var panel: root.activeTopPanel || root.peekPanel

        property var sized: null
        property bool shrinking: false

        onPanelChanged: {
            shrinking = panel === null || (panel === root.peekPanel && sized !== null && sized !== root.peekPanel && sized !== notificationPopup && sized !== liveActivity);
            settling = panel === null && sized !== null;
            settling ? settleTimer.restart() : settleTimer.stop();
            sized = panel;
        }
        Component.onCompleted: sized = panel

        slabWidth: sized === liveActivity ? Math.max(liveActivity.implicitWidth, root.barSlabWidth) : (sized ? sized.implicitWidth : root.barSlabWidth)
        slabHeight: sized ? sized.implicitHeight : root.barSlabHeight
        property bool settling: false
        opacity: panel || settling ? 1 : 0

        Timer {
            id: settleTimer
            interval: root.closeDuration
            onTriggered: topStage.settling = false
        }

        Behavior on slabWidth {
            enabled: !root.barLayout || root.barLayout.loaded
            SpringMotion {
                easing.type: topStage.shrinking ? Easing.OutCubic : Easing.OutBack
                duration: topStage.shrinking ? root.closeDuration : Palette.Theme.motionDefault
            }
        }
        Behavior on slabHeight {
            enabled: !root.barLayout || root.barLayout.loaded
            SpringMotion {
                easing.type: topStage.shrinking ? Easing.OutCubic : Easing.OutBack
                duration: topStage.shrinking ? root.closeDuration : Palette.Theme.motionDefault
            }
        }
        Behavior on opacity {
            FadeMotion {}
        }

        ControlCenter {
            id: controlCenterItem
            maxWidth: root.width
            maxHeight: root.height
            notificationCenter: root.notificationCenter
            bar: root.bar
            idleService: root.idleService
            levelsService: root.levelsService
            media: mediaPanelItem
        }

        PowerMenu {
            id: powerMenuItem
            maxWidth: root.width
        }

        ToolMenu {
            id: toolMenuItem
            maxWidth: root.width
            bar: root.bar
        }

        MediaPanel {
            id: mediaPanelItem
            island: root.island
        }

        PolkitPanel {
            id: polkitItem
            maxWidth: root.width
        }

        SharePicker {
            id: sharePickerItem
            maxWidth: root.width
        }

        NotificationPopup {
            id: notificationPopup
            center: root.notificationCenter
        }

        LiveActivity {
            id: liveActivity
            bar: root.bar
            baseHeight: root.barSlabHeight
        }
    }

    Binding {
        target: root.bar
        property: "centerCovered"
        value: topStage.panel !== null && root.stageColor.a < 1
        when: root.bar !== null
    }

    Binding {
        target: root.bar
        property: "centerActivityVisible"
        value: root.peekPanel === liveActivity
        when: root.bar !== null
    }

    Notch {
        id: bottomStage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.frameInset
        bottomAligned: true
        island: root.island
        islandGap: 8
        wingSize: root.stageWing
        slabRadius: Palette.Theme.radiusLarge
        color: root.dockOnStage ? Palette.Theme.dockSurface : root.stageColor
        tintOpacity: root.stageTint

        Behavior on color {
            ColorMotion {}
        }

        readonly property var panel: root.activeBottomPanel ? root.activeBottomPanel : (root.dockShown ? dockItem : null)

        property var sized: null
        property bool shrinking: false
        onPanelChanged: {
            shrinking = panel === null || panel === dockItem;
            settling = panel === null && sized !== null;
            settling ? bottomSettleTimer.restart() : bottomSettleTimer.stop();
            sized = panel;
        }
        Component.onCompleted: sized = panel

        slabWidth: sized ? sized.implicitWidth : 120
        slabHeight: sized ? sized.implicitHeight : 0
        property bool settling: false
        opacity: panel || settling ? 1 : 0

        Timer {
            id: bottomSettleTimer
            interval: root.closeDuration
            onTriggered: bottomStage.settling = false
        }

        Behavior on slabWidth {
            SpringMotion {
                easing.type: bottomStage.shrinking ? Easing.OutCubic : Easing.OutBack
                duration: bottomStage.shrinking ? root.closeDuration : Palette.Theme.motionDefault
            }
        }
        Behavior on slabHeight {
            SpringMotion {
                easing.type: bottomStage.shrinking ? Easing.OutCubic : Easing.OutBack
                duration: bottomStage.shrinking ? root.closeDuration : Palette.Theme.motionDefault
            }
        }
        Behavior on opacity {
            FadeMotion {}
        }

        Dock {
            id: dockItem

            visible: bottomStage.panel === dockItem || dockSlot.reveal > 0
            maxWidth: root.width
            widgetsService: root.widgetsService
        }

        Launcher {
            id: launcherItem
            maxWidth: root.width
            serviceManager: serviceManagerItem
            shaderService: shaderService
            klickService: klickService
            widgetsService: root.widgetsService
            settingsWindow: root.settingsWindow
        }

        ThemePicker {
            id: themePickerItem
            maxWidth: root.width
            maxHeight: root.height
            service: themeService
        }

        Clipboard {
            id: clipboardItem
            maxWidth: root.width
            maxHeight: root.height
            service: clipboardService
        }

        ServiceManager {
            id: serviceManagerItem
            maxWidth: root.width
            maxHeight: root.height
        }

        CalendarPanel {
            id: calendarPickerItem
            maxWidth: root.width
            maxHeight: root.height
        }

        BarLayoutPicker {
            id: barLayoutPickerItem
            maxWidth: root.width
            service: root.barLayout
        }

        WallpaperPicker {
            id: wallpaperPickerItem
            maxWidth: root.width
            maxHeight: root.height
            themeService: themeService
        }
    }

    Repeater {
        model: root.topPanels
        delegate: PanelSlot {
            required property var modelData
            panel: modelData
            onOpening: root.presentOnly(panel)
            stage: topStage
        }
    }
    Repeater {
        model: root.bottomPanels
        delegate: PanelSlot {
            required property var modelData
            panel: modelData
            onOpening: root.presentOnly(panel)
            stage: bottomStage
            fromBottom: true
        }
    }
    PanelSlot {
        panel: notificationPopup
        stage: topStage
    }
    PanelSlot {
        panel: liveActivity
        stage: topStage
    }
    PanelSlot {
        id: dockSlot
        panel: dockItem
        stage: bottomStage
        fromBottom: true
    }

    DockPopups {
        id: dockPopups
        dock: dockItem
    }
}

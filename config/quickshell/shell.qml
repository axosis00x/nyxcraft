//@ pragma DropExpensiveFonts
import Quickshell
import Quickshell.Io
import QtQuick
import "modules/bar"
import "modules/lockscreen"
import "modules/notification"
import "modules/osd"
import "modules/overlay"
import "modules/settings"
import "modules/widgets"
import "modules/workspaces"
import "services"

ShellRoot {
    id: root
    NotificationCenter {
        id: notificationCenter
    }
    BarLayoutService {
        id: barLayoutService
    }
    WidgetsService {
        id: widgetsService
    }
    WidgetLayer {
        widgetsService: widgetsService
        barLayout: barLayoutService
    }
    PanelOverlay {
        id: overlay
        notificationCenter: notificationCenter
        bar: barLoader.item
        idleService: idleService
        levelsService: levelsService
        barLayout: barLayoutService
        settingsWindow: settingsWindow
        widgetsService: widgetsService
    }

    ShellSettings {
        id: shellSettings
    }
    ToolkitService {}
    SettingsWindow {
        id: settingsWindow
        shellSettings: shellSettings
        controlCenter: overlay.controlCenter
        levelsService: levelsService
        widgetsService: widgetsService
        themeService: overlay.themes
        barLayout: barLayoutService

        onAboutToOpen: overlay.closeActive()
    }
    WorkspacesService {
        id: workspacesServiceInstance
    }
    WorkspaceOverview {
        id: workspaceOverview
        service: workspacesServiceInstance
    }
    Osd {
        id: mainOsd
    }

    ScreenFrame {
        barLayout: barLayoutService
    }
    LockScreen {
        id: lockScreen
    }

    Binding {
        target: Quickshell
        property: "watchFiles"
        value: !lockScreen.isLocked
    }
    LevelsService {
        id: levelsService
        osd: mainOsd
    }
    IdleService {
        id: idleService
        lockScreen: lockScreen
    }
    IpcHandler {
        target: "shell"
        function reload(): void {
            if (!lockScreen.isLocked)
                Quickshell.reload(false);
        }
    }

    Loader {
        id: barLoader
        active: barLayoutService.loaded

        sourceComponent: Bar {
            barLayout: barLayoutService
            widgetService: widgetsService
            workspacesService: workspacesServiceInstance
            launcher: overlay.launcher
            controlCenter: overlay.controlCenter
            powerMenu: overlay.powerMenu
            mediaPanel: overlay.mediaPanel
            toolMenu: overlay.toolMenu
            toggleSettings: () => settingsWindow.shown ? settingsWindow.close() : settingsWindow.open()
        }
    }
}

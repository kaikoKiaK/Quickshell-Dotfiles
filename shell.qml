pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "modules/bar/"
import "modules/bar/popouts/calendar"
import "modules/bar/popouts/media"
import "modules/bar/popouts/monitors"
import "modules/bar/popouts/systemmonitor"
import "modules/launcher/"
import "modules/settings"
import "modules/wallpaperChanger"
import "modules/lockscreen"
import "modules/notification"

ShellRoot {
    id: shellRoot

    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool wallpaperPickerOpen: false

    IpcHandler {
        target: "toggleLauncher"
        function launch() {
            shellRoot.launcherOpen = !shellRoot.launcherOpen;
        }
    }

    IpcHandler {
        target: "settings"
        function toggle() {
            shellRoot.settingsOpen = !shellRoot.settingsOpen;
        }
        function open() {
            shellRoot.settingsOpen = true;
        }
        function close() {
            shellRoot.settingsOpen = false;
        }
    }

    IpcHandler {
        target: "wallpaperPicker"
        function handle() {
            shellRoot.wallpaperPickerOpen = !shellRoot.wallpaperPickerOpen;
        }
        function toggle() {
            handle();
        }
        function open() {
            shellRoot.wallpaperPickerOpen = true;
        }
        function close() {
            shellRoot.wallpaperPickerOpen = false;
        }
    }

    IpcHandler {
        target: "activateLockscreen"
        function handle() {
            LockState.lock();
        }
    }

    IpcHandler {
        target: "aiChat"
        function toggle() {
            const focused = Hyprland.focusedMonitor?.name;
            for (const instance of screenVariants.instances) {
                if (instance.modelData.name === focused) {
                    instance.aiChatWidget.popoutOpen = !instance.aiChatWidget.popoutOpen;
                    return;
                }
            }
        }
    }

    IpcHandler {
        target: "notifications"
        function toggle() {
            const focused = Hyprland.focusedMonitor?.name;
            for (const instance of screenVariants.instances) {
                if (instance.modelData.name === focused) {
                    instance.clockWidget.toggleCenter();
                    return;
                }
            }
        }
    }

    IpcHandler {
        target: "emoji"
        function open() {
            search("");
        }
        function search(query: string) {
            shellRoot.launcherOpen = true;
            const focused = Hyprland.focusedMonitor?.name;
            for (const instance of screenVariants.instances) {
                if (instance.modelData.name === focused) {
                    // Wait for the launcher's visibility handler to reset first.
                    Qt.callLater(() => instance.launcher.openEmoji(query));
                    return;
                }
            }
        }
    }

    LockContext {
        id: lockContext
        onUnlocked: LockState.unlock()
    }

    WlSessionLock {
        id: lock
        locked: LockState.locked
        WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                context: lockContext
            }
        }
    }

    Variants {
        id: screenVariants
        model: Quickshell.screens

        delegate: Item {
            id: screenRoot
            required property ShellScreen modelData
            property alias aiChatWidget: bar.aiChatWidget
            property alias clockWidget: bar.clockWidget
            property alias launcher: launcher

            WallpaperChanger {
                targetScreen: screenRoot.modelData
            }

            WallpaperPicker {
                targetScreen: screenRoot.modelData
                pickerVisible: shellRoot.wallpaperPickerOpen && (screenRoot.modelData.name === Hyprland.focusedMonitor?.name)
                onCloseRequested: shellRoot.wallpaperPickerOpen = false
            }

            Bar {
                id: bar
                targetScreen: screenRoot.modelData
            }

            CalendarPopout {
                targetScreen: screenRoot.modelData
                barHeight: bar.barHeight
                clockWidget: bar.clockWidget
                visible: bar.clockWidget.showCalendar
            }

            NotificationCenter {
                targetScreen: screenRoot.modelData
                barHeight: bar.barHeight
                clockWidget: bar.clockWidget
                visible: bar.clockWidget.showCenter
            }

            MediaPopout {
                targetScreen: screenRoot.modelData
                barHeight: bar.barHeight
                audioWidget: bar.audioWidget
            }

            MonitorsPopout {
                targetScreen: screenRoot.modelData
                barHeight: bar.barHeight
                monitorsWidget: bar.monitorsWidget
            }

            SystemMonitorPopout {
                targetScreen: screenRoot.modelData
                barHeight: bar.barHeight
                cpuMemoryWidget: bar.cpuMemoryWidget
            }

            Launcher {
                id: launcher
                targetScreen: screenRoot.modelData

                // 1. Keep it reading declaratively from the root state
                launcherVisible: shellRoot.launcherOpen && (screenRoot.modelData.name === Hyprland.focusedMonitor.name)

                // 2. Catch the close event from Launcher.qml and pass it up
                onCloseRequested: {
                    shellRoot.launcherOpen = false;
                }

                onCommandRequested: commandId => {
                    if (commandId === "open-settings")
                        shellRoot.settingsOpen = true;
                }
            }

            SettingsWindow {
                targetScreen: screenRoot.modelData
                settingsVisible: shellRoot.settingsOpen && (screenRoot.modelData.name === Hyprland.focusedMonitor.name)
                onCloseRequested: shellRoot.settingsOpen = false
            }
        }
    }
}

pragma ComponentBehavior: Bound
import "../../theme"

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../popouts/tray"

// StatusNotifierItem host rendered as a compact icon strip in the bar.
// Left click activates, right click opens the item's DBusMenu (if any),
// middle click calls secondaryActivate and the wheel is forwarded to scroll().
Item {
    id: root

    // The bar's PanelWindow, used to anchor the menu overlay to the whole screen.
    required property var barWindow

    readonly property var screen: barWindow && barWindow.screen ? barWindow.screen : null
    readonly property int screenWidth: screen ? screen.width : 1920
    readonly property int screenHeight: screen ? screen.height : 1080

    implicitWidth: items.length > 0 ? row.implicitWidth + 12 : 0
    implicitHeight: parent ? parent.height : 35

    // Passive items are meant to be hidden by the host, per the SNI spec.
    readonly property var items: SystemTray.items.values.filter(item => item.status !== Status.Passive)

    function resolveIcon(icon) {
        if (!icon)
            return "";
        // Absolute paths, file URLs and qrc resources are already usable.
        if (icon.indexOf("/") !== -1 || icon.indexOf(":") !== -1)
            return icon;
        const path = Quickshell.iconPath(icon, true);
        return path !== "" ? path : icon;
    }

    Rectangle {
        anchors.fill: parent
        visible: root.items.length > 0
        radius: 5
        color: Theme.background
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 0

        Repeater {
            model: root.items

            delegate: Item {
                id: slot
                required property var modelData
                required property int index

                width: 28
                height: root.height

                // Place the menu under the icon, right aligned, kept on screen.
                function positionMenu() {
                    const p = slot.mapToItem(null, 0, 0);
                    const w = Math.min(trayMenu.implicitWidth, root.screenWidth - 12);
                    const h = Math.min(trayMenu.implicitHeight, root.screenHeight - 12);
                    trayMenu.x = Math.max(6, Math.min(p.x + slot.width - w, root.screenWidth - w - 6));
                    trayMenu.y = Math.min(p.y + slot.height + 4, root.screenHeight - h - 6);
                }

                function openMenu() {
                    slot.positionMenu();
                    menuPopup.visible = true;
                    focusGrab.active = true;
                    trayMenu.forceActiveFocus();
                }

                Rectangle {
                    id: hoverBackground
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 4
                    color: (mouseArea.containsMouse || menuPopup.visible) ? Theme.surfaceHover : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: root.resolveIcon(slot.modelData.icon)
                    sourceSize.width: 36
                    sourceSize.height: 36
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    visible: source !== "" && status === Image.Ready
                }

                // Fallback for items that ship no resolvable icon.
                Text {
                    anchors.centerIn: parent
                    visible: !icon.visible
                    text: (slot.modelData.title || "?").substring(0, 1).toUpperCase()
                    color: Theme.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }

                Rectangle {
                    visible: slot.modelData.status === Status.NeedsAttention
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.accent
                    anchors.right: icon.right
                    anchors.bottom: icon.bottom
                    anchors.rightMargin: -1
                    anchors.bottomMargin: -1
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            // Menu-driven indicators (network, chat apps, ...)
                            // almost always want the menu on a plain click.
                            if (slot.modelData.hasMenu)
                                slot.openMenu();
                            else
                                slot.modelData.activate();
                        } else if (mouse.button === Qt.RightButton) {
                            if (slot.modelData.hasMenu)
                                slot.openMenu();
                            else
                                slot.modelData.secondaryActivate();
                        } else if (mouse.button === Qt.MiddleButton) {
                            slot.modelData.secondaryActivate();
                        }
                    }

                    onWheel: wheel => slot.modelData.scroll(wheel.angleDelta.y, false)
                }

                // Fullscreen overlay: the menu and all of its submenus live in
                // one window, and a Hyprland focus grab dismisses it on clicks
                // outside. Qt's own popup grab is unreliable for layer shells.
                PopupWindow {
                    id: menuPopup
                    visible: false
                    onVisibleChanged: {
                        if (!menuPopup.visible)
                            focusGrab.active = false;
                    }
                    anchor.window: root.barWindow
                    anchor.rect: Qt.rect(0, 0, 1, 1)
                    anchor.edges: Edges.Top | Edges.Left
                    anchor.gravity: Edges.Bottom | Edges.Right
                    anchor.adjustment: PopupAdjustment.None
                    grabFocus: false
                    color: "transparent"
                    implicitWidth: root.screenWidth
                    implicitHeight: root.screenHeight

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onClicked: menuPopup.visible = false
                        onWheel: wheel => wheel.accepted = true
                    }

                    TrayMenu {
                        id: trayMenu
                        menuHandle: slot.modelData.menu
                        active: menuPopup.visible
                        closeAll: () => {
                            menuPopup.visible = false;
                        }

                        onImplicitWidthChanged: {
                            if (menuPopup.visible)
                                slot.positionMenu();
                        }
                        onImplicitHeightChanged: {
                            if (menuPopup.visible)
                                slot.positionMenu();
                        }
                    }
                }

                // Dismiss the menu when clicking outside of it, and keep
                // keyboard focus on the overlay while it is open.
                HyprlandFocusGrab {
                    id: focusGrab
                    active: false
                    windows: [menuPopup]
                    onCleared: menuPopup.visible = false
                }
            }
        }
    }
}

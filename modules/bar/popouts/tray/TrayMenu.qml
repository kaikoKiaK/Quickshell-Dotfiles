pragma ComponentBehavior: Bound
import "../../../theme"

import QtQuick
import QtQuick.Window
import Quickshell

// Renders one level of a DBusMenu tree.
//
// The menu itself is a plain item that lives inside a fullscreen popup
// overlay owned by SystemTrayWidget. Submenus are drawn as siblings of the
// panel (not as extra windows), positioned next to the active row, so the
// whole tree shares one input-grabbing window.
Item {
    id: root

    property var menuHandle: null
    // Assigned by the tray widget to dismiss the whole menu tree.
    property var closeAll: null
    // False while the host overlay is hidden, so open submenus can be collapsed.
    property bool active: true
    // The row whose submenu is currently shown, if any.
    property var activeRow: null

    // Includes deeper submenu levels so a parent does not close while the
    // pointer is inside a grandchild menu.
    readonly property bool hovered: panelHover.hovered || (submenuLoader.item ? submenuLoader.item.hovered : false)
    readonly property bool submenuHovered: submenuLoader.item ? submenuLoader.item.hovered : false
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : 1920
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : 1080
    readonly property int maxHeight: Math.max(120, Math.min(560, screenHeight - 60))

    // Measure the widest row instead of the column, whose implicit width is
    // pinned to its explicit width by the positioner.
    readonly property real contentWidth: {
        let widest = 0;
        for (let i = 0; i < rowRepeater.count; i++) {
            const r = rowRepeater.itemAt(i);
            if (r && !r.isSeparator)
                widest = Math.max(widest, r.implicitWidth);
        }
        return widest;
    }

    implicitWidth: Math.max(200, Math.min(contentWidth + 12, 460))
    implicitHeight: Math.min(column.implicitHeight + 12, maxHeight)
    width: implicitWidth
    height: implicitHeight

    focus: true

    onMenuHandleChanged: root.activeRow = null
    onActiveChanged: {
        if (!root.active)
            root.activeRow = null;
    }
    onSubmenuHoveredChanged: {
        if (!root.submenuHovered)
            closeTimer.restart();
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.background
        border.width: 1
        border.color: Theme.border
    }

    HoverHandler {
        id: panelHover
    }

    // Swallow clicks on the panel background so they do not dismiss the menu.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: 6
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        onContentYChanged: root.activeRow = null

        Column {
            id: column
            width: flick.width
            spacing: 1

            QsMenuOpener {
                id: opener
                menu: root.menuHandle
            }

            Repeater {
                id: rowRepeater
                model: opener.children

                delegate: MenuRow {
                    menuActive: root.active
                }
            }
        }
    }

    // Submenu of the currently active row. Kept as a sibling item so it can
    // extend past this panel without being clipped. The loader stays active
    // once opened so submenus are not rebuilt on every hover.
    Loader {
        id: submenuLoader
        z: 10
        active: false
        visible: root.activeRow !== null && root.active
        source: "TrayMenu.qml"

        onVisibleChanged: {
            if (visible)
                active = true;
        }

        x: {
            if (!root.activeRow)
                return 0;
            const p = root.activeRow.mapToItem(root, 0, 0);
            const w = item ? item.implicitWidth : 180;
            const panelX = root.mapToItem(null, 0, 0).x;
            const right = p.x + root.activeRow.width + 8;
            if (panelX + right + w + 8 <= root.screenWidth)
                return right;
            return Math.max(6 - panelX, p.x - w - 8);
        }

        y: {
            if (!root.activeRow)
                return 0;
            const p = root.activeRow.mapToItem(root, 0, 0);
            const h = item ? item.implicitHeight : 0;
            const panelY = root.mapToItem(null, 0, 0).y;
            const absY = panelY + p.y - 6;
            return Math.max(6, Math.min(absY, root.screenHeight - h - 6)) - panelY;
        }

        onLoaded: {
            item.menuHandle = Qt.binding(() => root.activeRow ? root.activeRow.entry : null);
            item.closeAll = Qt.binding(() => root.closeAll);
            item.active = Qt.binding(() => submenuLoader.visible);
        }
    }

    Timer {
        id: closeTimer
        interval: 280
        onTriggered: {
            if (root.activeRow && !root.activeRow.rowHovered && !root.submenuHovered)
                root.activeRow = null;
        }
    }

    Keys.onEscapePressed: {
        if (root.closeAll)
            root.closeAll();
    }

    // One row of the menu. Handles separators, check/radio marks, icons,
    // hover highlighting and opening submenus.
    component MenuRow: Item {
        id: row

        required property var modelData
        property bool menuActive: true

        readonly property var entry: modelData
        readonly property bool isSeparator: entry ? entry.isSeparator === true : false
        readonly property bool isEnabled: entry ? entry.enabled === true : false
        readonly property bool hasChildren: entry ? entry.hasChildren === true : false
        readonly property bool checked: entry ? entry.checkState === Qt.Checked : false
        readonly property bool rowHovered: mouseArea.containsMouse
        readonly property bool expanded: root.activeRow === row

        readonly property string entryText: entry ? (entry.text || "") : ""

        // Some indicators (notably Solaar) append the device's battery state
        // to its menu label, e.g. "MX Master 3: Battery: 75% (discharging)".
        // Split that tail off so it can be rendered as its own badge instead
        // of being cut away by the title's elision.
        readonly property var batteryMatch: entryText.match(/^(.*?)(?:[:\s]+)(\d{1,3}\s*%(?:\s*\([^)]*\))?)\s*$/)
        readonly property string titleText: batteryMatch ? batteryMatch[1].replace(/[:\s]+$/, "") : entryText
        readonly property string batteryText: batteryMatch ? batteryMatch[2] : ""

        TextMetrics {
            id: textMetrics
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
            text: row.titleText
        }

        TextMetrics {
            id: batteryMetrics
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.weight: Font.DemiBold
            text: row.batteryText
        }

        implicitHeight: isSeparator ? 9 : 28
        implicitWidth: contentRow.implicitWidth + 20
        width: parent ? parent.width : implicitWidth

        onMenuActiveChanged: {
            if (!row.menuActive)
                openTimer.stop();
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 5
            color: (mouseArea.containsMouse || row.expanded) && !row.isSeparator && row.isEnabled ? Theme.surfaceHover : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Rectangle {
            visible: row.isSeparator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            height: 1
            color: Theme.border
        }

        Row {
            id: contentRow
            visible: !row.isSeparator
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: row.height
            spacing: 7

            Item {
                width: 14
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    text: {
                        if (!row.entry || !row.checked)
                            return "";
                        return row.entry.buttonType === QsMenuButtonType.RadioButton ? "" : "";
                    }
                    color: Theme.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                }
            }

            Item {
                width: row.entry && row.entry.icon ? 16 : 0
                height: parent.height

                Image {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: row.entry && row.entry.icon ? row.entry.icon : ""
                    sourceSize.width: 32
                    sourceSize.height: 32
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }

            Text {
                width: Math.min(textMetrics.advanceWidth, 240)
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: row.titleText
                color: !row.isEnabled ? Theme.textFaint : mouseArea.containsMouse ? Theme.textBright : Theme.textSoft
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                elide: Text.ElideRight
                maximumLineCount: 1

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            Text {
                width: row.batteryText !== "" ? batteryMetrics.advanceWidth : 0
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                visible: row.batteryText !== ""
                text: row.batteryText
                color: row.isEnabled ? Theme.accent : Theme.textFaint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                width: row.hasChildren ? 10 : 0
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                visible: row.hasChildren
                text: ""
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 9
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: row.isEnabled && !row.isSeparator ? Qt.PointingHandCursor : Qt.ArrowCursor

            onEntered: {
                if (!row.hasChildren || !row.isEnabled)
                    return;
                closeTimer.stop();
                openTimer.restart();
            }

            onExited: {
                openTimer.stop();
                closeTimer.restart();
            }

            onClicked: {
                if (row.isSeparator || !row.isEnabled)
                    return;

                if (row.hasChildren) {
                    openTimer.stop();
                    closeTimer.stop();
                    root.activeRow = root.activeRow === row ? null : row;
                } else {
                    row.entry.triggered();
                    if (root.closeAll)
                        root.closeAll();
                }
            }
        }

        Timer {
            id: openTimer
            interval: 130
            onTriggered: {
                if (row.hasChildren && row.isEnabled)
                    root.activeRow = row;
            }
        }
    }
}


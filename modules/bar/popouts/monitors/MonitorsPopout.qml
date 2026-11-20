import Quickshell
import QtQuick
import "../animations"

PanelWindow {
    id: root
    required property ShellScreen targetScreen
    required property int barHeight
    required property var monitorsWidget

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + card.height + card.border.width * 2
    color: "transparent"
    exclusiveZone: 0

    readonly property bool open: root.monitorsWidget.showMonitors
    property real progress: open ? 1 : 0
    Behavior on progress {
        Anim {
            type: Anim.FastSpatial
        }
    }

    // Keep the layer surface mapped even while the popup is closed. Creating
    // and first-painting it on open costs several hundred milliseconds, which
    // made the popup feel unresponsive. The mask keeps the window click-through
    // while hidden and limits input to the popup card while visible.
    visible: true
    mask: Region {
        item: (root.open || root.progress > 0) ? card : null
    }

    property bool popoutHovered: false
    property bool comboOpen: false

    function refreshPopupHover() {
        root.monitorsWidget.popupHovered = root.popoutHovered || root.comboOpen;
    }

    MonitorsController {
        id: monitorController
        open: root.open
    }

    MonitorsCard {
        id: card
        controller: monitorController
        progress: root.progress

        onHoverChanged: function (hovered) {
            root.popoutHovered = hovered;
            root.refreshPopupHover();
        }

        onComboStateChanged: function (isOpen) {
            root.comboOpen = isOpen;
            root.refreshPopupHover();
        }
    }
}

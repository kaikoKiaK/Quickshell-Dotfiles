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

    readonly property bool maskActive: root.open || root.progress > 0

    // Keep the layer surface mapped even while the popup is closed. Creating
    // and first-painting it on open costs several hundred milliseconds, which
    // made the popup feel unresponsive. The mask keeps the window click-through
    // while hidden and limits input to the popup card while visible.
    //
    // Use the card's layout geometry instead of `item: card`: Region maps an
    // item through its current transform and only listens to x/y/width/height
    // changes. The card's open animation scales it from 0.94 to 1, so an item
    // based mask would stay stuck at the smaller size and leave the card's
    // right edge outside the input region, dismissing the popup when hovered.
    visible: true
    mask: Region {
        x: root.maskActive ? card.x : 0
        y: root.maskActive ? card.y : 0
        width: root.maskActive ? card.width : 0
        height: root.maskActive ? card.height : 0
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

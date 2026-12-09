pragma ComponentBehavior: Bound
import "../theme"
import "../bar/popouts/animations"

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

// Bottom sheet for choosing a wallpaper. Opened through the
// `wallpaperPicker` IPC target in shell.qml.
PanelWindow {
    id: root
    required property ShellScreen targetScreen

    // shell.qml keeps this true while the picker is open, and only the
    // focused monitor receives pickerVisible = true.
    property bool pickerVisible: false
    signal closeRequested

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusiveZone: 0
    color: "transparent"
    visible: root.pickerVisible
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.pickerVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property int edgeMargin: 24
    readonly property int thumbWidth: 176
    readonly property int thumbHeight: 99

    function close() {
        root.closeRequested();
    }

    Item {
        id: keyHandler
        anchors.fill: parent
        focus: root.pickerVisible

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Escape) {
                root.close();
                event.accepted = true;
            }
        }
    }

    // Give the horizontal list a frame to lay out before centering the
    // current wallpaper, otherwise positionViewAtIndex runs against a zero
    // width and leaves the selection hidden at the edge.
    Timer {
        id: positionTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (root.pickerVisible && wallpaperList.count > 0) {
                wallpaperList.positionViewAtIndex(WallpaperManager.currentIndex, ListView.Center);
                wallpaperList.updateCenteredIndex();
            }
        }
    }

    Connections {
        target: WallpaperManager
        function onCurrentIndexChanged() {
            if (root.pickerVisible)
                positionTimer.restart();
        }
    }

    onPickerVisibleChanged: {
        if (root.pickerVisible) {
            keyHandler.forceActiveFocus();
            positionTimer.restart();
        }
    }

    // Clicking anywhere outside the sheet dismisses it.
    Rectangle {
        anchors.fill: parent
        color: Theme.black
        opacity: root.pickerVisible ? 0.45 : 0

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        TapHandler {
            onTapped: root.close()
        }
    }

    Rectangle {
        id: card

        readonly property int contentMargin: 18

        width: Math.min(parent.width - root.edgeMargin * 2, 1200)
        height: contentMargin + header.height + 10 + wallpaperList.height + contentMargin
        x: (parent.width - width) / 2
        y: root.pickerVisible ? parent.height - height - root.edgeMargin : parent.height
        radius: 12
        color: Theme.background
        border.color: Theme.border
        border.width: 1
        clip: true

        opacity: root.pickerVisible ? 1 : 0

        Behavior on y {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        // Consume clicks on the sheet so they don't reach the backdrop.
        TapHandler {}

        RowLayout {
            id: header
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: card.contentMargin
                rightMargin: card.contentMargin
                topMargin: card.contentMargin
            }
            height: 24
            spacing: 8

            Text {
                text: "Wallpapers"
                color: Theme.text
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
                font.weight: Font.Bold
            }

            Text {
                text: WallpaperManager.wallpapers.length
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }

            Item {
                Layout.fillWidth: true
            }

            Text {
                text: "Click to apply"
                color: Theme.textFaint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }
        }

        ListView {
            id: wallpaperList
            anchors {
                left: parent.left
                right: parent.right
                top: header.bottom
                leftMargin: card.contentMargin
                rightMargin: card.contentMargin
                topMargin: 10
            }
            height: root.thumbHeight * 2 + 12
            orientation: ListView.Horizontal
            // Leave enough room for the 2x centre card so it doesn't cover
            // the neighbouring cards.
            spacing: 108
            clip: true
            model: WallpaperManager.wallpapers
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 4000

            // The item closest to the viewport centre, and its immediate
            // neighbours, are the only cards kept visible.
            property int centeredIndex: 0

            function nearestItem() {
                let closest = null;
                let closestDistance = Infinity;

                const children = contentItem.children;
                for (let i = 0; i < children.length; ++i) {
                    const child = children[i];
                    if (child.index === undefined || child.centerDistance === undefined)
                        continue;
                    if (child.centerDistance < closestDistance) {
                        closestDistance = child.centerDistance;
                        closest = child;
                    }
                }

                return closest;
            }

            function updateCenteredIndex() {
                const closest = nearestItem();
                if (closest)
                    centeredIndex = closest.index;
            }

            Component.onCompleted: updateCenteredIndex()
            onContentXChanged: updateCenteredIndex()

            // Space before the first and after the last card so the 2x centre
            // card can be fully centred without being clipped at the ends.
            readonly property real edgeSpacer: Math.max(0, (width - root.thumbWidth) / 2 - spacing / 2)
            header: Item {
                width: wallpaperList.edgeSpacer
                height: 1
            }
            footer: Item {
                width: wallpaperList.edgeSpacer
                height: 1
            }

            onCountChanged: {
                updateCenteredIndex();
                if (root.pickerVisible)
                    positionTimer.restart();
            }

            onWidthChanged: {
                updateCenteredIndex();
                if (root.pickerVisible)
                    positionTimer.restart();
            }

            // Snap the card nearest to the viewport centre back into place
            // after a wheel scroll, drag or flick.
            function snapToNearest() {
                if (!root.pickerVisible)
                    return;

                const closest = nearestItem();
                if (!closest)
                    return;

                const maxX = Math.max(0, contentWidth - width);
                const target = Math.max(0, Math.min(maxX, closest.x + closest.width / 2 - width / 2));
                if (Math.abs(contentX - target) < 0.5)
                    return;

                snapAnimation.stop();
                snapAnimation.from = contentX;
                snapAnimation.to = target;
                snapAnimation.start();
            }

            Timer {
                id: snapTimer
                interval: 80
                repeat: false
                onTriggered: wallpaperList.snapToNearest()
            }

            NumberAnimation {
                id: snapAnimation
                target: wallpaperList
                property: "contentX"
                duration: 130
                easing.type: Easing.OutCubic
            }

            onMovementStarted: snapAnimation.stop()
            onMovementEnded: snapTimer.restart()

            // Let a vertical mouse wheel scroll the horizontal strip.
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function (event) {
                    snapAnimation.stop();
                    const maxX = Math.max(0, wallpaperList.contentWidth - wallpaperList.width);
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                    wallpaperList.contentX = Math.max(0, Math.min(maxX, wallpaperList.contentX - delta));
                    snapTimer.restart();
                    event.accepted = true;
                }
            }

            ScrollBar.horizontal: ScrollBar {
                policy: ScrollBar.AsNeeded
                contentItem: Rectangle {
                    implicitHeight: 4
                    radius: 2
                    color: Theme.textFaint
                }
                background: Item {}
            }

            delegate: Item {
                id: thumb

                required property string modelData
                required property int index

                width: root.thumbWidth
                height: wallpaperList.height

                // How close this card is to the centre of the viewport.
                readonly property real centerDistance: Math.abs((x + width / 2) - (wallpaperList.contentX + wallpaperList.width / 2))
                readonly property real centerFocus: {
                    if (wallpaperList.width <= 1)
                        return 1;
                    const t = Math.min(1, thumb.centerDistance / (wallpaperList.width * 0.5));
                    return Math.pow(1 - t, 1.8);
                }

                // Let the cards next to the centre stay near their layout size
                // so the jump to the 2x centre feels connected, then taper
                // them down towards the edges.
                readonly property real centerBoost: Math.pow(thumb.centerFocus, 5)
                readonly property real focusOpacity: 0.3 + 0.7 * Math.pow(thumb.centerFocus, 0.8)
                readonly property int slotDistance: thumb.index - wallpaperList.centeredIndex

                // Only the centred card and two cards on each side are shown.
                property real slotOpacity: Math.abs(thumb.slotDistance) <= 2 ? 1 : 0

                // Pull cards in smoothly once they are past the first side
                // slot. Basing this on distance instead of the discrete slot
                // avoids jumps when the centre card changes while scrolling.
                readonly property real pullStart: root.thumbWidth + wallpaperList.spacing
                readonly property real pullDistance: (root.thumbWidth + wallpaperList.spacing) * 2 - thumb.pullStart
                readonly property real visualPull: {
                    if (thumb.centerDistance <= thumb.pullStart)
                        return 0;
                    const t = Math.min(1, (thumb.centerDistance - thumb.pullStart) / thumb.pullDistance);
                    return t * 115;
                }
                readonly property bool leftOfCenter: (x + width / 2) < (wallpaperList.contentX + wallpaperList.width / 2)
                readonly property real cardScale: 0.6 + 0.75 * thumb.centerFocus + 0.65 * thumb.centerBoost

                Behavior on slotOpacity {
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }

                opacity: thumb.focusOpacity * thumb.slotOpacity
                enabled: thumb.slotOpacity > 0.01
                z: thumb.centerFocus

                Rectangle {
                    id: thumbCard

                    // Resize the card itself instead of scaling it, so the
                    // image mask and border are rendered crisply at the final
                    // size.
                    width: root.thumbWidth * thumb.cardScale
                    height: root.thumbHeight * thumb.cardScale
                    anchors.verticalCenter: parent.verticalCenter
                    x: (thumb.width - width) / 2 + (thumb.visualPull > 0.01 ? (thumb.leftOfCenter ? thumb.visualPull : -thumb.visualPull) : 0)
                    radius: 10 * thumb.cardScale
                    color: Theme.surface
                    clip: true
                    antialiasing: true

                    Image {
                        id: thumbImage

                        anchors.fill: parent
                        source: thumb.modelData
                        sourceSize.width: root.thumbWidth * 2
                        sourceSize.height: root.thumbHeight * 2
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: false
                    }

                    // Rounded alpha mask for the preview image.
                    Rectangle {
                        id: thumbMask

                        anchors.fill: parent
                        radius: thumbCard.radius
                        color: "white"
                        visible: false
                        antialiasing: true
                        layer.enabled: true
                        layer.smooth: true
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: thumbImage
                        maskSource: thumbMask
                        maskEnabled: true
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    // Darken distant cards in addition to fading them.
                    Rectangle {
                        anchors.fill: parent
                        radius: thumbCard.radius
                        color: Theme.black
                        opacity: (1 - thumb.centerFocus) * 0.35
                    }

                    // Border on top so it follows the rounded image corners.
                    Rectangle {
                        anchors.fill: parent
                        radius: thumbCard.radius
                        color: "transparent"
                        antialiasing: true
                        border.width: thumb.index === WallpaperManager.currentIndex ? 2 : 1
                        border.color: thumb.index === WallpaperManager.currentIndex ? Theme.accent : (thumbHover.hovered ? Theme.borderStrong : Theme.border)

                        Behavior on border.color {
                            CAnim {}
                        }
                    }

                    // Keep the current wallpaper clearly marked in the strip.
                    Rectangle {
                        visible: thumb.index === WallpaperManager.currentIndex
                        width: 22 * thumb.cardScale
                        height: 22 * thumb.cardScale
                        radius: width / 2
                        anchors {
                            top: parent.top
                            right: parent.right
                            margins: 6 * thumb.cardScale
                        }
                        color: Theme.accent
                        border.color: Theme.background
                        border.width: 2

                        Text {
                            anchors.centerIn: parent
                            text: "✓"
                            color: Theme.background
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12 * thumb.cardScale
                            font.weight: Font.Bold
                        }
                    }

                    HoverHandler {
                        id: thumbHover
                    }

                    TapHandler {
                        cursorShape: Qt.PointingHandCursor
                        onTapped: {
                            WallpaperManager.select(thumb.index);
                            root.close();
                        }
                    }
                }
            }
        }
    }
}

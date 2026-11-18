import QtQuick
import "../Animations"

Item {
    id: slider
    required property string title
    required property int from
    required property int to
    property string suffix: ""
    property int value: from
    property real dragValue: -1
    property string fillColor: "#8caaee"
    property bool showPercent: false
    signal committed(int v)

    readonly property int effectiveValue: dragValue >= 0 ? Math.round(dragValue) : value
    readonly property int displayValue: showPercent ? Math.round((effectiveValue - from) / (to - from) * 100) : effectiveValue

    anchors.left: parent.left
    anchors.leftMargin: 3
    anchors.right: parent.right
    anchors.rightMargin: 8
    implicitHeight: 52

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 30
        height: 8
        radius: 4
        color: "#2a2a2a"

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * (slider.effectiveValue - slider.from) / (slider.to - slider.from)
            radius: parent.radius
            color: slider.fillColor
            opacity: slider.dragValue >= 0 ? 1 : 0.6

            Behavior on width {
                enabled: slider.dragValue < 0
                Anim {
                    type: Anim.FastSpatial
                }
            }
            Behavior on color {
                CAnim {}
            }
            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }
        }
    }

    Rectangle {
        id: thumb
        width: 30
        height: 30
        radius: width / 2
        color: slider.dragValue >= 0 ? "#ffffff" : "#dddddd"
        border.color: "#101010"
        border.width: 1
        y: track.y + (track.height - height) / 2
        x: track.x + (slider.effectiveValue - slider.from) / (slider.to - slider.from) * track.width - width / 2
        scale: slider.dragValue >= 0 ? 1.2 : 1.0

        Text {
            anchors.centerIn: parent
            text: slider.displayValue + slider.suffix
            color: "#101010"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 9
            font.weight: Font.Bold
        }

        Behavior on x {
            enabled: slider.dragValue < 0
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on color {
            CAnim {}
        }
    }

    Text {
        anchors.top: parent.top
        anchors.left: parent.left
        text: slider.title
        color: "#888888"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
    }

    MouseArea {
        // Half the thumb sticks out past the track at 0% and 100%,
        // so extend the hit area to cover the whole thumb.
        anchors.fill: parent
        anchors.leftMargin: -thumb.width / 2
        anchors.rightMargin: -thumb.width / 2
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            updateVal(mouse.x);
        }
        onPositionChanged: function (mouse) {
            if (pressed)
                updateVal(mouse.x);
        }
        onReleased: slider.dragValue = -1

        function updateVal(mx) {
            let x = mapToItem(slider, mx, 0).x;
            let ratio = Math.max(0, Math.min(1, (x - track.x) / track.width));
            let v = Math.round(slider.from + ratio * (slider.to - slider.from));
            slider.dragValue = v;
            slider.committed(v);
        }
    }
}

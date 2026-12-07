import "../../../theme"
import QtQuick
import "../animations"

Item {
    id: slider
    width: 40

    property string label: ""
    property real volume: 0
    property color accentTop: Theme.accent
    property color accentBottom: Theme.accent
    property real dragVolume: -1

    readonly property real ratio: Math.max(0, Math.min(1, (dragVolume >= 0 ? dragVolume : volume) / 100))

    signal volumeDragged(int volume)

    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        y: 20
        width: trackHover.hovered || slider.dragVolume >= 0 ? 10 : 6
        height: parent.height - 56
        radius: width / 2
        color: Theme.border

        Behavior on width {
            Anim {
                type: Anim.FastEffects
            }
        }

        Rectangle {
            id: fill
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: parent.height * slider.ratio
            radius: parent.radius
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: slider.accentTop
                }
                GradientStop {
                    position: 1.0
                    color: slider.accentBottom
                }
            }
            Behavior on height {
                enabled: slider.dragVolume < 0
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
        x: (slider.width - width) / 2
        y: track.y + (1 - slider.ratio) * track.height - height / 2
        color: slider.dragVolume >= 0 ? Theme.textBright : Theme.textSoft
        border.color: Theme.background
        border.width: 1
        scale: slider.dragVolume >= 0 ? 1.12 : trackHover.hovered ? 1.06 : 1.0

        Text {
            anchors.centerIn: parent
            text: Math.round(slider.ratio * 100) + "%"
            color: Theme.background
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 9
            font.weight: Font.Bold
        }

        Behavior on y {
            enabled: slider.dragVolume < 0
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

    HoverHandler {
        id: trackHover
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width + 4
        horizontalAlignment: Text.AlignHCenter
        text: slider.label
        color: Theme.textMuted
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        elide: Text.ElideRight
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            updateVol(mouse.y);
        }
        onReleased: slider.dragVolume = -1
        onPositionChanged: function (mouse) {
            if (pressed)
                updateVol(mouse.y);
        }
        function updateVol(my) {
            let trackTop = track.y;
            let trackH = track.height;
            let vol = 1 - ((my - trackTop) / trackH);
            // snap to 5% steps
            vol = Math.max(0, Math.min(100, Math.round(vol * 100 / 5) * 5));
            slider.dragVolume = vol;
            slider.volumeDragged(vol);
        }
    }
}

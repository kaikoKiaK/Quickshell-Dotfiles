import QtQuick

Item {
    id: slider
    width: 40

    property string label: ""
    property real volume: 0
    property color accentTop: "#8caaee"
    property color accentBottom: "#8caaee"
    property real dragVolume: -1

    signal volumeDragged(int volume)

    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        y: 24
        width: trackHover.hovered ? 10 : 6
        height: parent.height - 56
        radius: width / 2
        color: "#2a2a2a"

        Behavior on width {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            id: fill
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: parent.height * Math.min((slider.dragVolume >= 0 ? slider.dragVolume : slider.volume) / 100, 1)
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
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    HoverHandler {
        id: trackHover
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        text: Math.round(slider.dragVolume >= 0 ? slider.dragVolume : slider.volume) + "%"
        color: "#888888"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width + 4
        horizontalAlignment: Text.AlignHCenter
        text: slider.label
        color: "#666666"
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
            vol = Math.max(0, Math.min(100, Math.round(vol * 100)));
            slider.dragVolume = vol;
            slider.volumeDragged(vol);
        }
    }
}

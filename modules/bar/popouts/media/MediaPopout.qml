pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import Quickshell.Io
import "../animations"

PanelWindow {
    id: root
    required property ShellScreen targetScreen
    required property int barHeight
    required property var audioWidget
    property int currentSinkIndex: 0

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + 348
    color: "transparent"
    exclusiveZone: 0
    visible: root.audioWidget.showMediaPopup && root.audioWidget.mediaTitle !== ""

    Rectangle {
        id: mediaPopout
        readonly property int sliderCount: root.audioWidget.mediaPlayers.length + root.audioWidget.extraAudioStreams.length
        // 48px per slider column, 8px gaps and 14px padding on each side of the panel.
        readonly property int slidersPanelWidth: sliderCount > 0 ? sliderCount * 56 - 8 + 28 : 0

        width: 500 + (sliderCount > 0 ? 16 + slidersPanelWidth : 0)
        height: 340
        y: 0
        anchors.left: parent.left
        anchors.leftMargin: root.audioWidget.x / 8
        radius: 8
        color: "#101010"
        border.color: "#2a2a2a"
        border.width: 1
        transformOrigin: Item.TopLeft

        opacity: root.audioWidget.showMediaPopup ? 1 : 0
        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        scale: root.visible ? 1 : 0
        Behavior on scale {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        HoverHandler {
            onHoveredChanged: root.audioWidget.popupHovered = hovered
        }

        Process {
            id: setPlayerVolProc
            property string targetPlayer: ""
            property real targetVolume: 0
            property bool isBrave: targetPlayer.indexOf("brave") === 0

            command: isBrave ? ["sh", "-c", "idx=$(pactl list sink-inputs | awk '/^Sink Input #/{gsub(\"#\",\"\",$3); idx=$3} /application\\.name = \"Brave\"/{print idx; exit}'); [ -n \"$idx\" ] && pactl set-sink-input-volume \"$idx\" " + Math.round(targetVolume * 100) + "%"] : ["playerctl", "--player=" + targetPlayer, "volume", String(targetVolume)]
        }
        Process {
            id: setSinkInputVolProc
            property int targetIndex: -1
            property real targetVolume: 0
            command: ["sh", "-c", "pactl set-sink-input-volume " + targetIndex + " " + Math.round(targetVolume * 100) + "%"]
        }
        Process {
            id: switchAudioSink
            property string targetSink: ""
            command: ["sh", "-c", "TARGET=\"" + targetSink + "\" && pactl set-default-sink \"$TARGET\" && pactl list short sink-inputs | awk '{print $1}' | xargs -I {} pactl move-sink-input {} \"$TARGET\""]
        }

        Process {
            id: volumeSound
            command: ["paplay", "/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"]
        }

        Row {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 16

            Item {
                id: leftContent
                width: parent.width - (slidersPanel.visible ? slidersPanel.width + parent.spacing : 0)
                height: parent.height

                Rectangle {
                    id: sinkToggleBtn
                    width: 28
                    height: 28
                    radius: width / 2
                    anchors.top: parent.top
                    anchors.right: parent.right
                    color: sinkToggleHover.hovered ? "#1e1e1e" : "transparent"
                    z: 1

                    Behavior on color {
                        CAnim {}
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.currentSinkIndex === 0 ? "󰋋" : "󰍹"
                        color: sinkToggleHover.hovered ? "#eeeeee" : "#666666"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 16
                    }

                    HoverHandler {
                        id: sinkToggleHover
                    }

                    TapHandler {
                        cursorShape: Qt.PointingHandCursor
                        onTapped: {
                            var sinks = ["alsa_output.pci-0000_01_00.1.hdmi-stereo-extra1", "alsa_output.usb-HP__Inc_HyperX_Virtual_Surround_Sound_00000000-00.analog-stereo"];
                            root.currentSinkIndex = root.currentSinkIndex === 0 ? 1 : 0;
                            switchAudioSink.targetSink = sinks[root.currentSinkIndex];
                            switchAudioSink.running = false;
                            Qt.callLater(() => switchAudioSink.running = true);
                        }
                    }
                }

                Text {
                    visible: !playerSwitcher.visible
                    text: "NOW PLAYING"
                    color: "#555555"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.topMargin: 7
                }

                Column {
                    id: trackHeader
                    spacing: 14
                    width: parent.width
                    anchors.top: parent.top
                    // Keep the title clear of the sink button when no player tabs are shown.
                    anchors.topMargin: playerSwitcher.visible ? 0 : 38

                    Row {
                        id: playerSwitcher
                        visible: root.audioWidget.mediaPlayersMeta.length > 1
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 6

                        Repeater {
                            model: root.audioWidget.mediaPlayersMeta

                            delegate: Rectangle {
                                id: tab
                                required property int index
                                required property var modelData
                                width: label.implicitWidth + 18
                                height: 24
                                radius: 6
                                color: tab.index === root.audioWidget.selectedPlayerIndex ? "#8caaee" : "#2a2a2a"

                                Behavior on color {
                                    CAnim {}
                                }

                                Text {
                                    id: label
                                    anchors.centerIn: parent
                                    text: tab.modelData.name.split(".")[0].toUpperCase()
                                    color: tab.index === root.audioWidget.selectedPlayerIndex ? "#101010" : "#888888"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                }

                                TapHandler {
                                    cursorShape: Qt.PointingHandCursor
                                    onTapped: {
                                        if (tab.index === root.audioWidget.selectedPlayerIndex)
                                            return;
                                        switchAnim.direction = tab.index > root.audioWidget.selectedPlayerIndex ? 1 : -1;
                                        switchAnim.targetIndex = tab.index;
                                        switchAnim.restart();
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        id: trackInfoClip
                        width: parent.width
                        height: titleArtistColumn.height
                        clip: true

                        Column {
                            id: titleArtistColumn
                            width: parent.width
                            spacing: 3

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: root.audioWidget.mediaTitle
                                color: "#eeeeee"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 18
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: root.audioWidget.mediaArtist
                                color: "#666666"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }
                    }
                }

                SequentialAnimation {
                    id: switchAnim
                    property int targetIndex: 0
                    property int direction: 1   // 1 = slide from right, -1 = slide from left

                    ParallelAnimation {
                        Anim {
                            target: titleArtistColumn
                            property: "x"
                            to: -switchAnim.direction * trackInfoClip.width
                            type: Anim.FastEffects
                        }
                        Anim {
                            target: titleArtistColumn
                            property: "opacity"
                            to: 0
                            type: Anim.FastEffects
                        }
                    }
                    ScriptAction {
                        script: {
                            root.audioWidget.selectPlayer(switchAnim.targetIndex);
                            titleArtistColumn.x = switchAnim.direction * trackInfoClip.width;
                        }
                    }
                    ParallelAnimation {
                        Anim {
                            target: titleArtistColumn
                            property: "x"
                            to: 0
                            type: Anim.FastEffects
                        }
                        Anim {
                            target: titleArtistColumn
                            property: "opacity"
                            to: 1
                            type: Anim.FastEffects
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 56

                    Item {
                        width: 44
                        height: 44
                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            color: prevPopupHover.hovered ? "#eeeeee" : "#666666"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 40
                            scale: prevPopupHover.hovered ? 1.2 : 1.0
                            Behavior on scale {
                                Anim {
                                    type: Anim.FastSpatial
                                }
                            }
                            Behavior on color {
                                CAnim {}
                            }
                            HoverHandler {
                                id: prevPopupHover
                            }
                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: {
                                    root.audioWidget.mediaPrevious.running = false;
                                    Qt.callLater(() => root.audioWidget.mediaPrevious.running = true);
                                }
                            }
                        }
                    }

                    Item {
                        width: 44
                        height: 44
                        Text {
                            anchors.centerIn: parent
                            text: root.audioWidget.isPlaying ? "󰏤" : "󰐊"
                            color: playPopupHover.hovered ? "#8caaee" : "#eeeeee"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 52
                            scale: playPopupHover.hovered ? 1.2 : 1.0
                            Behavior on scale {
                                Anim {
                                    type: Anim.FastSpatial
                                }
                            }
                            Behavior on color {
                                CAnim {}
                            }
                            HoverHandler {
                                id: playPopupHover
                            }
                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: {
                                    root.audioWidget.mediaPlay.running = false;
                                    Qt.callLater(() => root.audioWidget.mediaPlay.running = true);
                                }
                            }
                        }
                    }

                    Item {
                        width: 44
                        height: 44
                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            color: nextPopupHover.hovered ? "#eeeeee" : "#666666"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 40
                            scale: nextPopupHover.hovered ? 1.2 : 1.0
                            Behavior on scale {
                                Anim {
                                    type: Anim.FastSpatial
                                }
                            }
                            Behavior on color {
                                CAnim {}
                            }
                            HoverHandler {
                                id: nextPopupHover
                            }
                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: {
                                    root.audioWidget.mediaNext.running = false;
                                    Qt.callLater(() => root.audioWidget.mediaNext.running = true);
                                }
                            }
                        }
                    }
                }

                Column {
                    id: seekArea
                    width: parent.width
                    anchors.bottom: parent.bottom
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 30

                        Rectangle {
                            id: seekBarContainer
                            width: parent.width
                            height: seekBarHover.hovered ? 18 : 8
                            anchors.verticalCenter: parent.verticalCenter
                            radius: 4
                            color: "#2a2a2a"

                            Behavior on height {
                                Anim {
                                    type: Anim.FastEffects
                                }
                            }

                            Rectangle {
                                width: root.audioWidget.mediaDuration > 0 ? parent.width * (root.audioWidget.mediaPosition / root.audioWidget.mediaDuration) : 0
                                height: parent.height
                                radius: parent.radius
                                color: "#8caaee"
                                Behavior on width {
                                    Anim {
                                        type: Anim.DefaultEffects
                                    }
                                }
                            }
                        }

                        HoverHandler {
                            id: seekBarHover
                        }

                        TapHandler {
                            cursorShape: Qt.PointingHandCursor
                            onTapped: function (event) {
                                var pos = event.position.x / parent.width;
                                root.audioWidget.mediaSeek(pos);
                            }
                        }
                    }

                    Row {
                        width: parent.width

                        Text {
                            id: posLabel
                            text: root.audioWidget.formatTime(root.audioWidget.mediaPosition)
                            color: "#666666"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }

                        Item {
                            width: parent.width - posLabel.implicitWidth - durLabel.implicitWidth
                            height: 1
                        }

                        Text {
                            id: durLabel
                            text: root.audioWidget.formatTime(root.audioWidget.mediaDuration)
                            color: "#666666"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }
                    }
                }
            }

            Rectangle {
                id: slidersPanel
                width: mediaPopout.slidersPanelWidth
                height: parent.height
                visible: mediaPopout.sliderCount > 0
                radius: 8
                color: "#151515"
                border.color: "#232323"
                border.width: 1

                Row {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8

                    Repeater {
                        model: root.audioWidget.mediaPlayers

                        delegate: PlayerVolumeSlider {
                            required property int index
                            required property var modelData
                            width: 48
                            height: parent.height

                            label: modelData.split(".")[0].toUpperCase()
                            volume: {
                                let vols = root.audioWidget.mediaPlayerVolumes;
                                return index < vols.length ? vols[index] : 0;
                            }
                            accentTop: modelData.indexOf("brave") === 0 ? "#ff5301" : modelData.indexOf("spotify") === 0 ? "#34bb63" : "#8caaee"
                            accentBottom: modelData.indexOf("brave") === 0 ? "#ff2301" : modelData.indexOf("spotify") === 0 ? "#32834e" : "#8caaee"

                            onVolumeDragged: function (vol) {
                                setPlayerVolProc.targetPlayer = modelData;
                                setPlayerVolProc.targetVolume = vol / 100;
                                setPlayerVolProc.running = false;
                                Qt.callLater(() => setPlayerVolProc.running = true);

                                // Optimistically update so the display already matches
                                // when dragVolume clears on release — avoids the bounce.
                                let vols = root.audioWidget.mediaPlayerVolumes.slice();
                                vols[index] = vol;
                                root.audioWidget.mediaPlayerVolumes = vols;

                                // Feedback sound (skipped if the previous one is still playing)
                                if (!volumeSound.running)
                                    volumeSound.running = true;
                            }
                        }
                    }

                    Repeater {
                        model: root.audioWidget.extraAudioStreams

                        delegate: PlayerVolumeSlider {
                            required property int index
                            required property var modelData
                            width: 48
                            height: parent.height

                            label: modelData.app.toUpperCase()
                            volume: {
                                let vols = root.audioWidget.extraAudioVolumes;
                                return index < vols.length ? vols[index] : 0;
                            }
                            accentTop: "#cba6f7"
                            accentBottom: "#a78bfa"

                            onVolumeDragged: function (vol) {
                                setSinkInputVolProc.targetIndex = modelData.index;
                                setSinkInputVolProc.targetVolume = vol / 100;
                                setSinkInputVolProc.running = false;
                                Qt.callLater(() => setSinkInputVolProc.running = true);

                                let vols = root.audioWidget.extraAudioVolumes.slice();
                                vols[index] = vol;
                                root.audioWidget.extraAudioVolumes = vols;

                                if (!volumeSound.running)
                                    volumeSound.running = true;
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import "../../../theme"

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
        color: Theme.background
        border.color: Theme.border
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
                    color: sinkToggleHover.hovered ? Theme.surfaceHover : "transparent"
                    z: 1

                    Behavior on color {
                        CAnim {}
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.currentSinkIndex === 0 ? "󰋋" : "󰍹"
                        color: sinkToggleHover.hovered ? Theme.text : Theme.textMuted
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
                    color: Theme.textFaint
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
                                color: tab.index === root.audioWidget.selectedPlayerIndex ? Theme.accent : Theme.border

                                Behavior on color {
                                    CAnim {}
                                }

                                Text {
                                    id: label
                                    anchors.centerIn: parent
                                    text: tab.modelData.name.split(".")[0].toUpperCase()
                                    color: tab.index === root.audioWidget.selectedPlayerIndex ? Theme.background : Theme.textDim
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
                                color: Theme.text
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
                                color: Theme.textMuted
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
                            color: prevPopupHover.hovered ? Theme.text : Theme.textMuted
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
                            color: playPopupHover.hovered ? Theme.accent : Theme.text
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
                            color: nextPopupHover.hovered ? Theme.text : Theme.textMuted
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
                            visible: !root.audioWidget.mediaIsLivestream
                            width: parent.width
                            height: seekBarHover.hovered ? 18 : 8
                            anchors.verticalCenter: parent.verticalCenter
                            radius: 4
                            color: Theme.border

                            Behavior on height {
                                Anim {
                                    type: Anim.FastEffects
                                }
                            }

                            Rectangle {
                                id: seekFill
                                width: root.audioWidget.mediaDuration > 0 ? parent.width * (root.audioWidget.mediaPosition / root.audioWidget.mediaDuration) : 0
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                                clip: true
                                Behavior on width {
                                    Anim {
                                        type: Anim.DefaultEffects
                                    }
                                }

                                // Continuously shifting gradient across the
                                // played portion while the track is playing.
                                Canvas {
                                    id: flowGradient
                                    property real phase: 0
                                    readonly property real tile: 220

                                    anchors.fill: parent
                                    visible: opacity > 0
                                    opacity: root.audioWidget.isPlaying && root.visible ? 1 : 0
                                    antialiasing: true
                                    renderStrategy: Canvas.Immediate

                                    onPhaseChanged: requestPaint()
                                    onWidthChanged: requestPaint()
                                    onHeightChanged: requestPaint()

                                    Behavior on opacity {
                                        Anim {
                                            type: Anim.FastEffects
                                        }
                                    }

                                    NumberAnimation on phase {
                                        running: root.audioWidget.isPlaying && root.visible && !root.audioWidget.mediaIsLivestream && seekFill.width > 0
                                        from: 0
                                        to: 1
                                        duration: 2200
                                        loops: Animation.Infinite
                                        easing.type: Easing.Linear
                                    }

                                    function cssColor(c) {
                                        return "rgba(" + Math.round(c.r * 255) + ", " + Math.round(c.g * 255) + ", " + Math.round(c.b * 255) + ", " + c.a + ")";
                                    }

                                    onPaint: {
                                        const ctx = getContext("2d");
                                        ctx.reset();
                                        ctx.clearRect(0, 0, width, height);

                                        // Follow the fill's rounded outline so the
                                        // gradient doesn't colour the cut-off corners.
                                        const r = Math.min(seekFill.radius, width / 2, height / 2);
                                        ctx.beginPath();
                                        ctx.roundedRect(0, 0, width, height, r, r);
                                        ctx.clip();

                                        // Tile a gradient that starts and ends on the
                                        // same colour. Shifting by one tile per cycle
                                        // makes the loop seamless.
                                        const shift = (phase * tile) % tile;
                                        for (let x = -tile + shift; x < width + tile; x += tile) {
                                            const grad = ctx.createLinearGradient(x, 0, x + tile, 0);
                                            grad.addColorStop(0.0, flowGradient.cssColor(Theme.accent));
                                            grad.addColorStop(0.25, flowGradient.cssColor(Theme.blueSoft));
                                            grad.addColorStop(0.5, flowGradient.cssColor(Theme.mauve));
                                            grad.addColorStop(0.75, flowGradient.cssColor(Theme.accentAlt));
                                            grad.addColorStop(1.0, flowGradient.cssColor(Theme.accent));
                                            ctx.fillStyle = grad;
                                            ctx.fillRect(x, 0, tile + 1, height);
                                        }
                                    }
                                }
                            }
                        }

                        // Streams have no seekable position, so replace the
                        // progress bar with a pulsing live indicator.
                        Row {
                            id: liveLabels
                            visible: root.audioWidget.mediaIsLivestream
                            anchors.centerIn: parent
                            spacing: 8

                            Item {
                                id: liveDot
                                width: 28
                                height: 28
                                anchors.verticalCenter: parent.verticalCenter

                                property int waveIndex: 0

                                function fireWave() {
                                    let ring = waveRepeater.itemAt(liveDot.waveIndex);
                                    if (ring)
                                        ring.fire();
                                    liveDot.waveIndex = (liveDot.waveIndex + 1) % waveRepeater.count;
                                }

                                Timer {
                                    id: waveTimer
                                    interval: 1500
                                    repeat: true
                                    running: root.audioWidget.mediaIsLivestream
                                    onTriggered: liveDot.fireWave()
                                    onRunningChanged: {
                                        if (running) {
                                            liveDot.waveIndex = 0;
                                            liveDot.fireWave();
                                        }
                                    }
                                }

                                Repeater {
                                    id: waveRepeater
                                    model: 2

                                    delegate: Rectangle {
                                        id: wave
                                        width: 10
                                        height: 10
                                        radius: width / 2
                                        anchors.centerIn: parent
                                        color: "transparent"
                                        border.color: Theme.error
                                        border.width: 1.5
                                        opacity: 0
                                        scale: 1

                                        function fire() {
                                            waveAnim.restart();
                                        }

                                        SequentialAnimation {
                                            id: waveAnim
                                            ParallelAnimation {
                                                NumberAnimation {
                                                    target: wave
                                                    property: "scale"
                                                    from: 1
                                                    to: 2.8
                                                    duration: 1200
                                                    easing.type: Easing.OutCubic
                                                }
                                                NumberAnimation {
                                                    target: wave
                                                    property: "opacity"
                                                    from: 0.85
                                                    to: 0
                                                    duration: 1200
                                                    easing.type: Easing.OutCubic
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 10
                                    height: 10
                                    radius: width / 2
                                    anchors.centerIn: parent
                                    color: Theme.error
                                }
                            }

                            Text {
                                text: "LIVE"
                                color: Theme.error
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        HoverHandler {
                            id: seekBarHover
                            enabled: !root.audioWidget.mediaIsLivestream
                        }

                        TapHandler {
                            enabled: !root.audioWidget.mediaIsLivestream
                            cursorShape: Qt.PointingHandCursor
                            onTapped: function (event) {
                                var pos = event.position.x / parent.width;
                                root.audioWidget.mediaSeek(pos);
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: timeLabels.implicitHeight

                        Row {
                            id: timeLabels
                            anchors.fill: parent
                            opacity: root.audioWidget.mediaIsLivestream ? 0 : 1

                            Text {
                                id: posLabel
                                text: root.audioWidget.formatTime(root.audioWidget.mediaPosition)
                                color: Theme.textMuted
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
                                color: Theme.textMuted
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                            }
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
                color: Theme.surfaceMedia
                border.color: Theme.borderSubtle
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
                            accentTop: modelData.indexOf("brave") === 0 ? Theme.braveTop : modelData.indexOf("spotify") === 0 ? Theme.spotifyTop : Theme.accent
                            accentBottom: modelData.indexOf("brave") === 0 ? Theme.braveBottom : modelData.indexOf("spotify") === 0 ? Theme.spotifyBottom : Theme.accent
                            property int lastSoundVolume: -1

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

                                // Beep once per 5% step, not on every mouse move
                                if (vol !== lastSoundVolume) {
                                    lastSoundVolume = vol;
                                    if (!volumeSound.running)
                                        volumeSound.running = true;
                                }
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
                            accentTop: Theme.mauve
                            accentBottom: Theme.violet
                            property int lastSoundVolume: -1

                            onVolumeDragged: function (vol) {
                                setSinkInputVolProc.targetIndex = modelData.index;
                                setSinkInputVolProc.targetVolume = vol / 100;
                                setSinkInputVolProc.running = false;
                                Qt.callLater(() => setSinkInputVolProc.running = true);

                                let vols = root.audioWidget.extraAudioVolumes.slice();
                                vols[index] = vol;
                                root.audioWidget.extraAudioVolumes = vols;

                                // Beep once per 5% step, not on every mouse move
                                if (vol !== lastSoundVolume) {
                                    lastSoundVolume = vol;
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
}

pragma ComponentBehavior: Bound
import "../../theme"

import QtQuick
import Quickshell.Io
import "../popouts/animations"
import "../../lockscreen"

Item {
    id: root
    implicitWidth: row.implicitWidth + 16
    implicitHeight: parent.height

    readonly property var buttons: [
        {
            icon: "",
            label: "lock",
            action: () => LockState.lock()
        },
        {
            icon: "󰒲",
            label: "suspend",
            cmd: ["systemctl", "suspend"]
        },
        {
            icon: "",
            label: "reboot",
            cmd: ["reboot"]
        },
        {
            icon: "⏻",
            label: "poweroff",
            cmd: ["poweroff"]
        },
    ]

    // One Z of the sleep icon; the delegate pulses these bottom-to-top.
    component SleepZ: Text {
        id: sleepZ

        property color baseColor: Theme.textBright
        property color hoverColor: Theme.accent
        property bool hovered: false
        property bool pulsing: false
        property real phase: 0
        property int pulseIndex: 0
        readonly property int pulseCount: 3
        readonly property real pulseAmplitude: 0.35
        readonly property real pulseWidth: 0.5

        text: "z"
        color: sleepZ.hovered ? sleepZ.hoverColor : sleepZ.baseColor
        font.family: "JetBrainsMono Nerd Font"
        font.weight: Font.Bold

        // Overlapping bottom-to-top wave: each Z starts before the previous
        // one finishes, so two can be mid-pulse at the same time.
        scale: {
            const width = sleepZ.pulseWidth;
            const spacing = (1 - width) / (sleepZ.pulseCount - 1);
            const t = (sleepZ.phase - sleepZ.pulseIndex * spacing) / width;
            if (t <= 0 || t >= 1)
                return 1.0;
            return 1.0 + sleepZ.pulseAmplitude * Math.sin(Math.PI * t);
        }
        Behavior on scale {
            enabled: !sleepZ.pulsing
            Anim {
                type: Anim.FastEffects
            }
        }
        Behavior on color {
            CAnim {
                duration: 150
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        radius: 5

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: root.buttons

                delegate: Rectangle {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property int iconSize: {
                        switch (btn.modelData.label) {
                        case "lock":
                            return 16;
                        case "suspend":
                            return 18;
                        default:
                            return 16;
                        }
                    }

                    width: 32
                    height: root.height - 10
                    radius: 4
                    color: hoverHandler.hovered ? Theme.surfaceAlt : "transparent"

                    Behavior on color {
                        CAnim {
                            duration: 150
                        }
                    }

                    readonly property color iconColor: {
                        switch (btn.modelData.label) {
                        case "lock":
                            return Theme.yellow;
                        case "suspend":
                            return Theme.textBright;
                        case "reboot":
                            return Theme.suspend;
                        case "poweroff":
                            return Theme.redPastel;
                        default:
                            return Theme.text;
                        }
                    }

                    readonly property color iconHoverColor: {
                        switch (btn.modelData.label) {
                        case "lock":
                            return Theme.yellowDark;
                        case "suspend":
                            return Theme.accent;
                        case "reboot":
                            return Theme.suspendHover;
                        case "poweroff":
                            return Theme.error;
                        default:
                            return Theme.text;
                        }
                    }

                    readonly property real iconRotation: {
                        if (!hoverHandler.hovered)
                            return 0;
                        switch (btn.modelData.label) {
                        case "poweroff":
                            return 15;
                        default:
                            return 0;
                        }
                    }

                    property real rebootSpin: 0
                    readonly property bool rebootSpinning: btn.modelData.label === "reboot" && hoverHandler.hovered

                    property real sleepPhase: 0
                    readonly property bool sleepPulsing: btn.modelData.label === "suspend" && hoverHandler.hovered && !tapHandler.pressed

                    Text {
                        id: iconText
                        anchors.centerIn: parent
                        visible: btn.modelData.label !== "lock" && btn.modelData.label !== "suspend"
                        text: btn.modelData.icon
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: btn.iconSize
                        color: hoverHandler.hovered ? btn.iconHoverColor : btn.iconColor

                        scale: tapHandler.pressed ? 0.85 : hoverHandler.hovered ? 1.2 : 1.0
                        Behavior on scale {
                            Anim {
                                type: Anim.FastEffects
                            }
                        }

                        rotation: btn.modelData.label === "reboot" ? btn.rebootSpin : btn.iconRotation
                        Behavior on rotation {
                            enabled: !btn.rebootSpinning
                            Anim {
                                type: Anim.SlowEffects
                            }
                        }

                        Behavior on color {
                            CAnim {
                                duration: 150
                            }
                        }
                    }

                    // Three separate Z glyphs so each one can pulse on its own.
                    Item {
                        id: sleepIcon
                        anchors.centerIn: parent
                        visible: btn.modelData.label === "suspend"
                        width: 24
                        height: 24

                        scale: tapHandler.pressed ? 0.85 : 1.0
                        Behavior on scale {
                            Anim {
                                type: Anim.FastEffects
                            }
                        }

                        SleepZ {
                            x: 2
                            y: 9
                            font.pixelSize: 12
                            baseColor: btn.iconColor
                            hoverColor: btn.iconHoverColor
                            hovered: hoverHandler.hovered
                            pulsing: btn.sleepPulsing
                            phase: btn.sleepPhase
                            pulseIndex: 0
                        }

                        SleepZ {
                            x: 10
                            y: 5
                            font.pixelSize: 9
                            baseColor: btn.iconColor
                            hoverColor: btn.iconHoverColor
                            hovered: hoverHandler.hovered
                            pulsing: btn.sleepPulsing
                            phase: btn.sleepPhase
                            pulseIndex: 1
                        }

                        SleepZ {
                            x: 17
                            y: 2
                            font.pixelSize: 7
                            baseColor: btn.iconColor
                            hoverColor: btn.iconHoverColor
                            hovered: hoverHandler.hovered
                            pulsing: btn.sleepPulsing
                            phase: btn.sleepPhase
                            pulseIndex: 2
                        }
                    }

                    // Shape-based lock so the shackle can genuinely morph
                    // between the closed and open positions on hover.
                    Canvas {
                        id: lockIcon
                        anchors.centerIn: parent
                        visible: btn.modelData.label === "lock"
                        width: 22
                        height: 22
                        antialiasing: true
                        renderStrategy: Canvas.Immediate

                        property real morph: hoverHandler.hovered ? 1 : 0
                        property color strokeColor: hoverHandler.hovered ? btn.iconHoverColor : btn.iconColor

                        Behavior on morph {
                            Anim {
                                type: Anim.SlowEffects
                            }
                        }

                        Behavior on strokeColor {
                            CAnim {
                                duration: 150
                            }
                        }

                        scale: tapHandler.pressed ? 0.85 : 1.0
                        Behavior on scale {
                            Anim {
                                type: Anim.FastEffects
                            }
                        }

                        onMorphChanged: requestPaint()
                        onStrokeColorChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()

                        onPaint: {
                            function lerp(a, b, t) {
                                return a + (b - a) * t;
                            }

                            const ctx = getContext("2d");
                            ctx.reset();
                            ctx.clearRect(0, 0, lockIcon.width, lockIcon.height);
                            ctx.scale(lockIcon.width / 24, lockIcon.height / 24);
                            ctx.fillStyle = lockIcon.strokeColor;
                            ctx.strokeStyle = lockIcon.strokeColor;
                            ctx.lineWidth = 2;
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";

                            // Lock body
                            ctx.beginPath();
                            ctx.roundedRect(5.5, 10.5, 13, 10.5, 2.2, 2.2);
                            ctx.fill();

                            // Keyhole cut out of the body
                            ctx.globalCompositeOperation = "destination-out";
                            ctx.beginPath();
                            ctx.arc(12, 14.6, 1.1, 0, Math.PI * 2);
                            ctx.fill();
                            ctx.beginPath();
                            ctx.moveTo(12, 15.5);
                            ctx.lineTo(12, 18);
                            ctx.lineWidth = 1.5;
                            ctx.stroke();

                            // Shackle: left leg stays planted, the right side
                            // lifts out of the body as morph goes 0 → 1.
                            ctx.globalCompositeOperation = "source-over";
                            ctx.lineWidth = 2;
                            const t = lockIcon.morph;
                            const rightX = lerp(15.5, 17, t);
                            const arcY = lerp(7, 5.2, t);
                            const ctrlY = lerp(4, 1.8, t);
                            const rightEndY = lerp(10.5, 7.6, t);

                            ctx.beginPath();
                            ctx.moveTo(8.5, 10.5);
                            ctx.lineTo(8.5, arcY);
                            ctx.bezierCurveTo(8.5, ctrlY, rightX, ctrlY, rightX, arcY);
                            ctx.lineTo(rightX, rightEndY);
                            ctx.stroke();
                        }
                    }

                    NumberAnimation {
                        target: btn
                        property: "sleepPhase"
                        from: 0
                        to: 1
                        duration: 1200
                        loops: Animation.Infinite
                        easing.type: Easing.Linear
                        running: btn.sleepPulsing
                        onRunningChanged: {
                            if (!running)
                                btn.sleepPhase = 0;
                        }
                    }

                    SequentialAnimation {
                        running: btn.rebootSpinning
                        loops: Animation.Infinite

                        NumberAnimation {
                            target: btn
                            property: "rebootSpin"
                            from: 0
                            to: 360
                            duration: 700
                            easing.type: Easing.InOutCubic
                        }

                        PauseAnimation {
                            duration: 500
                        }

                        onStopped: {
                            if (btn.rebootSpin % 360 !== 0)
                                btn.rebootSpin = 0;
                        }
                    }

                    Process {
                        id: proc
                        command: btn.modelData.cmd ?? []
                    }

                    TapHandler {
                        id: tapHandler
                        onTapped: {
                            if (btn.modelData.action)
                                btn.modelData.action();
                            else
                                proc.running = true;
                        }
                    }

                    HoverHandler {
                        id: hoverHandler
                        cursorShape: Qt.PointingHandCursor
                    }
                }
            }
        }
    }
}

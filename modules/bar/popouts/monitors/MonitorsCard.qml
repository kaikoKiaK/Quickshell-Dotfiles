import "../../../theme"
import QtQuick
import "./components"

Rectangle {
    id: card
    required property MonitorsController controller
    property real progress: 0

    signal hoverChanged(bool hovered)
    signal comboStateChanged(bool isOpen)

    width: 500
    height: contentColumn.implicitHeight + contentColumn.anchors.topMargin + contentColumn.anchors.bottomMargin
    y: 0
    anchors.left: parent.left
    anchors.leftMargin: 10
    radius: 8
    color: Theme.background
    border.color: Theme.border
    border.width: 1
    transformOrigin: Item.TopLeft

    HoverHandler {
        onHoveredChanged: card.hoverChanged(hovered)
    }

    scale: 0.94 + 0.06 * card.progress
    // Keep the card painted while closed (at a visually imperceptible
    // opacity) so the first open doesn't pay for shader/text warm-up.
    opacity: card.progress > 0 ? Math.min(1, card.progress * 3) : 0

    ColorUtils {
        id: colors
    }

    // The controller resets its state without touching the controls, so keep
    // the combo selections in sync whenever its model or values change.
    function syncCombos() {
        monitorsCombo.currentIndex = card.controller.selectedMonitor;
        inputsCombo.currentIndex = card.controller.activeInputIndex;
    }

    Connections {
        target: card.controller
        function onMonitorsChanged() {
            card.syncCombos();
        }
        function onSelectedMonitorChanged() {
            card.syncCombos();
        }
        function onActiveInputIndexChanged() {
            inputsCombo.currentIndex = card.controller.activeInputIndex;
        }
    }

    Component.onCompleted: card.syncCombos()

    Column {
        id: contentColumn
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        anchors.topMargin: 22
        anchors.bottomMargin: 22
        spacing: 12

        Item {
            width: parent.width
            height: 24

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Monitors"
                color: Theme.text
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            Rectangle {
                id: refreshButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                radius: 6
                color: refreshArea.containsMouse && !card.controller.detecting ? Theme.surfaceActive : "transparent"
                opacity: card.controller.detecting ? 0.5 : 1

                Text {
                    anchors.centerIn: parent
                    text: "\u27f3"
                    color: Theme.textBody
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                }

                MouseArea {
                    id: refreshArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !card.controller.detecting
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.controller.refresh()
                }
            }
        }

        Row {
            spacing: 12

            Column {
                width: 220
                spacing: 6

                Text {
                    text: "Monitor"
                    color: Theme.textDim
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                }

                MonitorCombo {
                    id: monitorsCombo
                    model: card.controller.monitors
                    placeholder: card.controller.detecting ? "Detecting\u2026" : "No monitors"
                    display: function (modelData) {
                        return (modelData.name.split(":")[1] || modelData.name);
                    }
                    onActivated: {
                        card.controller.selectMonitor(currentIndex);
                        card.hoverChanged(true);
                    }
                    onPopupOpened: card.comboStateChanged(true)
                    onPopupClosed: card.comboStateChanged(false)
                }

                Text {
                    width: parent.width
                    visible: card.controller.detecting || card.controller.detectError.length > 0 || card.controller.monitors.length === 0
                    text: card.controller.detecting ? "Detecting monitors\u2026" : (card.controller.detectError.length > 0 ? card.controller.detectError : "No DDC monitors detected")
                    color: card.controller.detectError.length > 0 ? Theme.pink : Theme.textMuted
                    wrapMode: Text.Wrap
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                }
            }

            Column {
                width: 220
                spacing: 6
                opacity: card.controller.currentBus !== "" ? 1 : 0.45

                Text {
                    visible: card.controller.selectedMonitor >= 0 && card.controller.selectedMonitor < card.controller.monitors.length && card.controller.monitors[card.controller.selectedMonitor].inputs.length > 0
                    text: "Input Source"
                    color: Theme.textDim
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                }

                MonitorCombo {
                    id: inputsCombo
                    model: card.controller.selectedMonitor >= 0 && card.controller.selectedMonitor < card.controller.monitors.length ? card.controller.monitors[card.controller.selectedMonitor].inputs : []
                    placeholder: "Select input"
                    enabled: card.controller.currentBus !== ""
                    onActivated: {
                        const inputs = card.controller.selectedMonitor >= 0 && card.controller.selectedMonitor < card.controller.monitors.length ? card.controller.monitors[card.controller.selectedMonitor].inputs : [];
                        if (currentIndex >= 0 && currentIndex < inputs.length)
                            card.controller.commitInput(inputs[currentIndex].hex);
                        card.hoverChanged(true);
                    }
                    onPopupOpened: card.comboStateChanged(true)
                    onPopupClosed: card.comboStateChanged(false)
                }
            }
        }

        SliderBar {
            id: brightnessSlider
            title: "Brightness (all monitors)"
            from: 0
            to: 100
            suffix: "%"
            value: card.controller.brightness
            fillColor: colors.brightnessColor(brightnessSlider.effectiveValue)
            enabled: card.controller.monitors.length > 0
            opacity: enabled ? 1 : 0.45
            onCommitted: function (v) {
                card.controller.commitBrightness(v);
            }
        }

        SliderBar {
            id: temperatureSlider
            title: "Temperature (all monitors)"
            from: 2500
            to: 6500
            suffix: "K"
            value: card.controller.temperature
            fillColor: colors.tempColor(temperatureSlider.effectiveValue)
            onCommitted: function (v) {
                card.controller.commitTemperature(v);
            }
        }

        SliderBar {
            id: volumeSlider
            title: "Volume (all monitors)"
            from: 0
            to: 100
            suffix: "%"
            value: card.controller.volume
            fillColor: Theme.green
            enabled: card.controller.monitors.length > 0
            opacity: enabled ? 1 : 0.45
            onCommitted: function (v) {
                card.controller.commitVolume(v);
            }
        }
    }
}

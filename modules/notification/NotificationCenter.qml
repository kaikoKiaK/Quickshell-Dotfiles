pragma ComponentBehavior: Bound
import "../theme"

import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../bar/popouts/animations"

// A history of past notifications. Opened by right-clicking the clock (or via
// the `notifications` IPC target); the live notification still morphs the clock
// through NotificationService.current.
PanelWindow {
    id: root

    required property ShellScreen targetScreen
    required property int barHeight
    required property var clockWidget

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + 520
    color: "transparent"
    exclusiveZone: 0

    readonly property int maxListHeight: 400

    Item {
        anchors.fill: parent

        // click outside the card to close the center
        MouseArea {
            anchors.fill: parent
            onClicked: root.clockWidget.closeCenter()
        }

        Rectangle {
            id: card
            width: 420
            height: Math.min(contentColumn.implicitHeight + 24, 480)
            anchors.horizontalCenter: parent.horizontalCenter
            radius: 8
            color: Theme.background
            border.color: Theme.border
            border.width: 1
            clip: true

            // consume clicks on the card so they don't close the center
            MouseArea {
                anchors.fill: parent
            }

            // close as soon as the cursor leaves the card
            HoverHandler {
                id: cardHover
                onHoveredChanged: {
                    if (hovered)
                        cardCloseTimer.stop();
                    else
                        cardCloseTimer.restart();
                }
            }

            Timer {
                id: cardCloseTimer
                interval: 150
                onTriggered: root.clockWidget.closeCenter()
            }

            scale: root.visible ? 1 : 0
            Behavior on scale {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }

            opacity: root.visible ? 1 : 0
            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }

            Behavior on height {
                Anim {
                    type: Anim.FastEffects
                }
            }

            Column {
                id: contentColumn
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 8

                RowLayout {
                    id: header
                    width: parent.width
                    height: 26
                    spacing: 8

                    Text {
                        text: "󰂚"
                        color: Theme.accent
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Notifications"
                        color: Theme.text
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: NotificationService.historyCount > 0
                        text: NotificationService.historyCount
                        color: Theme.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Rectangle {
                        id: dndButton
                        implicitWidth: dndLabel.implicitWidth + 16
                        height: 22
                        radius: 5
                        color: NotificationService.dnd ? Theme.criticalSurface : (dndArea.containsMouse ? Theme.surfaceHoverAlt : Theme.surface)
                        border.width: 1
                        border.color: NotificationService.dnd ? Theme.critical : Theme.border

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                        Behavior on border.color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Text {
                            id: dndLabel
                            anchors.centerIn: parent
                            text: NotificationService.dnd ? "DND on" : "DND"
                            color: NotificationService.dnd ? Theme.critical : Theme.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: dndArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.dnd = !NotificationService.dnd
                        }
                    }

                    Rectangle {
                        id: clearButton
                        implicitWidth: clearLabel.implicitWidth + 16
                        height: 22
                        radius: 5
                        color: clearArea.containsMouse ? Theme.surfaceHoverAlt : Theme.surface
                        border.width: 1
                        border.color: Theme.border

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            color: Theme.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: clearArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.clearHistory()
                        }
                    }
                }

                ListView {
                    id: list
                    width: parent.width
                    height: NotificationService.history.length > 0 ? Math.min(contentHeight, root.maxListHeight) : 0
                    clip: true
                    model: NotificationService.history
                    spacing: 8
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        contentItem: Rectangle {
                            implicitWidth: 4
                            radius: 2
                            color: Theme.textFaint
                        }
                        background: Item {}
                    }

                    delegate: NotificationCard {
                        required property var modelData

                        width: list.width
                        entry: modelData
                        onRemoveRequested: NotificationService.removeHistory(modelData.key)
                    }
                }

                Text {
                    visible: NotificationService.history.length === 0
                    width: parent.width
                    topPadding: 8
                    bottomPadding: 12
                    horizontalAlignment: Text.AlignHCenter
                    text: "No notifications yet"
                    color: Theme.textMuted
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }
    }
}

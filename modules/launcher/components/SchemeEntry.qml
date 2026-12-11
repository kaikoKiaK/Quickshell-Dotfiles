pragma ComponentBehavior: Bound
import "../../theme"

import QtQuick

Rectangle {
    id: root

    required property string schemeId
    required property string schemeName
    required property string schemeDescription
    required property var schemeColors
    required property bool isSelected
    required property bool isCurrent
    required property int itemIndex

    signal activated
    signal hoverChanged(int idx)

    implicitHeight: 52
    width: parent ? parent.width : 0
    radius: 6
    color: root.isSelected ? Theme.selection : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: 80
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.text
        opacity: root.isSelected ? 0.07 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 80
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.color: Theme.accent
        border.width: 1
        opacity: root.isSelected ? 0.6 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 80
            }
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        // Palette glyph tile
        Rectangle {
            id: paletteTile
            width: 30
            height: 30
            radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: root.isSelected ? Theme.surfaceActive : Theme.surfaceSubtle

            Behavior on color {
                ColorAnimation {
                    duration: 80
                }
            }

            Text {
                anchors.centerIn: parent
                text: "󰏘"
                color: root.isSelected ? Theme.accent : Theme.textDim
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
                Behavior on color {
                    ColorAnimation {
                        duration: 80
                    }
                }
            }
        }

        Column {
            id: labelColumn
            width: parent.width - paletteTile.width - swatches.width - currentBadge.width - parent.spacing * 3
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: root.schemeName
                color: root.isSelected ? Theme.text : Theme.textSecondary
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 14
                font.weight: root.isSelected ? Font.Medium : Font.Normal
                elide: Text.ElideRight
                Behavior on color {
                    ColorAnimation {
                        duration: 80
                    }
                }
            }

            Text {
                width: parent.width
                text: root.schemeDescription
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        // Preview of the colours this scheme uses.
        Row {
            id: swatches
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: root.schemeColors

                Rectangle {
                    required property string modelData
                    width: 14
                    height: 14
                    radius: 3
                    color: modelData
                    border.color: Qt.rgba(1, 1, 1, 0.18)
                    border.width: 1
                }
            }
        }

        Rectangle {
            id: currentBadge
            visible: root.isCurrent
            width: root.isCurrent ? currentLabel.implicitWidth + 14 : 0
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.surfaceActive
            border.color: Theme.accent
            border.width: 1

            Text {
                id: currentLabel
                anchors.centerIn: parent
                text: "Current"
                color: Theme.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
            }
        }
    }

    HoverHandler {
        onHoveredChanged: if (hovered)
            root.hoverChanged(root.itemIndex)
    }

    TapHandler {
        cursorShape: Qt.PointingHandCursor
        onTapped: root.activated()
    }
}

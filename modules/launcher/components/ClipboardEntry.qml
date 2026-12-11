pragma ComponentBehavior: Bound
import "../../theme"

import QtQuick

Rectangle {
    id: root

    required property string preview
    required property int lines
    required property int chars
    required property bool isSelected
    required property int itemIndex

    signal activated
    signal hoverChanged(int idx)

    implicitHeight: 56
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

        Rectangle {
            id: glyphTile
            width: 26
            height: 26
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
                text: "\uf0ea"
                color: root.isSelected ? Theme.accent : Theme.textDim
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 14
                Behavior on color {
                    ColorAnimation {
                        duration: 80
                    }
                }
            }
        }

        Column {
            width: parent.width - glyphTile.width - copyLabel.width - parent.spacing * 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: root.preview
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
                text: root.lines > 1 ? root.lines + " lines · " + root.chars + " chars" : root.chars + " chars"
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Text {
            id: copyLabel
            width: 34
            anchors.verticalCenter: parent.verticalCenter
            text: "Copy"
            color: Theme.accent
            opacity: root.isSelected ? 0.9 : 0
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 10

            Behavior on opacity {
                NumberAnimation {
                    duration: 80
                }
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

pragma ComponentBehavior: Bound

import "../../theme"

import QtQuick

Rectangle {
    id: root

    required property string emoji
    required property string emojiName
    required property string category
    required property bool isSelected
    required property int itemIndex

    signal activated
    signal hoverChanged(int idx)

    implicitHeight: 44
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

        // Let the system emoji font render the glyph (no explicit family).
        Text {
            id: glyph
            width: 26
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: root.emoji
            font.pixelSize: 22
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - glyph.width - categoryLabel.width - parent.spacing * 2
            text: root.emojiName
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
            id: categoryLabel
            anchors.verticalCenter: parent.verticalCenter
            text: root.category
            color: Theme.textGhost
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 10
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

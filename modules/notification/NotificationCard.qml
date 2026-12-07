pragma ComponentBehavior: Bound
import "../theme"

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: root

    // A plain snapshot from NotificationService.history, so it survives after
    // the live Notification object has been expired/closed.
    property var entry: null
    signal removeRequested

    readonly property int urgency: root.entry ? root.entry.urgency : NotificationUrgency.Normal
    readonly property color accent: {
        if (root.urgency === NotificationUrgency.Critical)
            return Theme.critical;
        if (root.urgency === NotificationUrgency.Low)
            return Theme.textDim;
        return Theme.accentAlt;
    }
    readonly property string iconSource: {
        if (!root.entry)
            return "";
        if (root.entry.image)
            return root.entry.image;
        if (!root.entry.appIcon)
            return "";
        if (root.entry.appIcon.startsWith("/"))
            return "file://" + root.entry.appIcon;
        return Quickshell.iconPath(root.entry.appIcon, true);
    }

    implicitHeight: content.implicitHeight + 24
    radius: 8
    color: hoverHandler.hovered ? Theme.surfaceAlt : Theme.surface
    border.width: 1
    border.color: hoverHandler.hovered ? Theme.borderStrong : Theme.border
    clip: true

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

    // urgency stripe on the left edge
    Rectangle {
        width: 3
        radius: 1.5
        color: root.accent
        anchors {
            left: parent.left
            leftMargin: 8
            top: parent.top
            topMargin: 10
            bottom: parent.bottom
            bottomMargin: 10
        }
    }

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            leftMargin: 18
            right: parent.right
            rightMargin: 30
            top: parent.top
            topMargin: 12
        }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Image {
                visible: root.iconSource !== ""
                source: root.iconSource
                sourceSize: Qt.size(28, 28)
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            Text {
                visible: root.iconSource === ""
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "󰂚"
                color: root.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 18
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.entry ? (root.entry.appName || "Notification") : ""
                    color: Theme.textDim
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: root.entry ? root.entry.summary : ""
                    color: Theme.text
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    font.bold: true
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            Text {
                Layout.alignment: Qt.AlignTop
                text: root.entry ? Qt.formatDateTime(new Date(root.entry.time), "hh:mm") : ""
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
            }
        }

        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.entry ? root.entry.body : ""
            textFormat: Text.StyledText
            color: Theme.textBody
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            maximumLineCount: 4
            elide: Text.ElideRight
        }
    }

    // close / remove-from-history button, revealed on hover
    Item {
        id: closeButton
        width: 18
        height: 18
        visible: hoverHandler.hovered
        anchors {
            top: parent.top
            right: parent.right
            margins: 6
        }

        Text {
            anchors.centerIn: parent
            text: "󰅖"
            color: closeArea.containsMouse ? Theme.text : Theme.textDim
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
        }

        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.removeRequested()
        }
    }

    HoverHandler {
        id: hoverHandler
    }
}

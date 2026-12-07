pragma ComponentBehavior: Bound
import "../../theme"

import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQuick.Effects
import "../../ai"

Item {
    id: root
    required property ShellScreen targetScreen
    property bool popoutOpen: false

    implicitWidth: iconWrapper.implicitWidth + 34
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        topRightRadius: 5
        bottomRightRadius: 5

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            topRightRadius: 5
            bottomRightRadius: 5
            opacity: hoverHandler.hovered ? 0.35 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.textBright
            topRightRadius: 5
            bottomRightRadius: 5
            opacity: hoverHandler.hovered ? 0.06 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }

        HoverHandler {
            id: hoverHandler
        }

        Item {
            id: iconWrapper
            width: 20
            height: 20
            anchors.centerIn: parent
            scale: hoverHandler.hovered ? 1.15 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutBack
                }
            }

            Image {
                id: iconSource
                anchors.fill: parent
                source: root.popoutOpen ? "../sources/svgs/robotFilled.svg" : "../sources/svgs/robotHollow.svg"
                sourceSize.width: iconWrapper.width
                sourceSize.height: iconWrapper.height
                fillMode: Image.PreserveAspectFit
                visible: false
            }

            MultiEffect {
                anchors.fill: iconSource
                source: iconSource
                colorization: 1.0
                colorizationColor: Theme.text

                Behavior on colorizationColor {
                    ColorAnimation {
                        duration: 150
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.popoutOpen = !root.popoutOpen
        }

        Loader {
            id: popoutLoader
            active: true
            sourceComponent: popoutComponent
        }
    }

    Component {
        id: popoutComponent

        PanelWindow {
            id: chatPanel
            screen: root.targetScreen
            visible: internalVisible

            property bool internalVisible: false

            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                left: true
            }

            implicitWidth: 720
            implicitHeight: 1025

            margins.left: root.popoutOpen ? 5 : -implicitWidth
            margins.top: 5

            Behavior on margins.left {
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }

            color: "transparent"

            onVisibleChanged: {
                if (visible) {
                    Qt.callLater(chatWindowInstance.focusInput);
                }
            }

            Timer {
                id: hideTimer
                interval: 260 // slightly longer than the Behavior duration
                onTriggered: chatPanel.internalVisible = false
            }

            Connections {
                target: root
                function onPopoutOpenChanged() {
                    if (root.popoutOpen) {
                        chatPanel.internalVisible = true;
                    } else {
                        hideTimer.start();
                    }
                }
            }

            Component.onCompleted: {
                internalVisible = root.popoutOpen;
            }

            Rectangle {
                anchors.fill: parent
                topLeftRadius: 8
                bottomLeftRadius: 8
                topRightRadius: 8
                bottomRightRadius: 8
                color: Theme.background
                border.color: Theme.border

                ChatWindow {
                    id: chatWindowInstance
                    anchors.fill: parent
                    anchors.margins: 16
                    onEscapePressed: root.popoutOpen = false
                }
            }
        }
    }
}

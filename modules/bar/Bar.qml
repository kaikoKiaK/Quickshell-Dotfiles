pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import "./components"

PanelWindow {
    id: bar
    required property ShellScreen targetScreen

    readonly property int barHeight: 45
    readonly property int cardRoom: 220

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + cardRoom
    color: "transparent"
    exclusiveZone: barHeight

    mask: Region {
        item: strip
        Region {
            item: clockWidget
        }
    }

    property alias audioWidget: audioWidget
    property alias clockWidget: clockWidget
    property alias monitorsWidget: monitorsWidget
    property alias systemTrayWidget: systemTrayWidget
    property alias cpuMemoryWidget: cpuMemoryWidget
    property alias aiChatWidget: aiChatToggle

    Item {
        id: strip
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: bar.barHeight

        WorkspacesWidget {
            id: workspacesWidget
            anchors.left: parent.left
            anchors.leftMargin: 19
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
            screen: bar.targetScreen
        }

        MonitorsWidget {
            id: monitorsWidget
            anchors.left: workspacesWidget.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }

        AudioWidget {
            id: audioWidget
            anchors.left: monitorsWidget.right
            anchors.leftMargin: -1
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }

        AIChatToggle {
            id: aiChatToggle
            targetScreen: bar.targetScreen
            anchors.left: audioWidget.right
            anchors.leftMargin: -1
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }

        NetworkWidget {
            id: networkWidget
            anchors.left: aiChatToggle.right
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
            anchors.leftMargin: 12
        }

        ClockWidget {
            id: clockWidget
            z: 1
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 5
            // anchors.centerIn: parent
            // height: parent.height - 10
        }

        SystemTrayWidget {
            id: systemTrayWidget
            barWindow: bar
            anchors.right: powerControlsWidget.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }

        CpuMemoryWidget {
            id: cpuMemoryWidget
            anchors.right: systemTrayWidget.left
            anchors.rightMargin: systemTrayWidget.implicitWidth > 0 ? 12 : 0
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }

        PowerControlsWidget {
            id: powerControlsWidget
            anchors.right: parent.right
            anchors.rightMargin: 19
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 10
        }
    }

    // Item {
    //     anchors.fill: parent
    //
    //
    // }
}

import "../../theme"
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../../notification/"

Item {
    id: root

    readonly property real baseHeight: parent.height - 10
    readonly property real cardWidth: 360

    property bool _showPopup: false

    // notification-center popout (history), toggled by right-clicking the clock
    property bool showCenter: false

    readonly property Notification notif: NotificationService.current
    readonly property bool morphed: notif !== null && !NotificationService.dnd

    // keep showing the last notification while we fade/shrink back
    property Notification lastNotif: null
    onNotifChanged: {
        if (notif) {
            lastNotif = notif;
            // don't let the calendar pop back open once the notification closes
            _showPopup = false;
        }
    }
    readonly property Notification shown: notif ? notif : lastNotif

    readonly property bool showCalendar: !morphed && _showPopup

    function toggleCalendar() {
        if (root.morphed)
            return;
        root._showPopup = !root._showPopup;
        if (root._showPopup)
            root.showCenter = false;
    }

    function closeCalendar() {
        root._showPopup = false;
    }

    function toggleCenter() {
        root.showCenter = !root.showCenter;
        if (root.showCenter)
            root._showPopup = false;
    }

    function closeCenter() {
        root.showCenter = false;
    }

    implicitWidth: morphed ? cardWidth : label.implicitWidth + 26
    implicitHeight: morphed ? details.implicitHeight + 30 : baseHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }
    }
    Behavior on implicitHeight {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }
    }

    readonly property color accent: {
        if (!shown)
            return Theme.accentAlt;
        if (shown.urgency === NotificationUrgency.Critical)
            return Theme.critical;
        if (shown.urgency === NotificationUrgency.Low)
            return Theme.textDim;
        return Theme.accentAlt;
    }

    // pause the 5s countdown while the card is hovered (counter, so multi-monitor is safe)
    property bool _holding: false
    function updateHold() {
        const want = morphed && hoverHandler.hovered;
        if (want === _holding)
            return;
        _holding = want;
        NotificationService.holds += want ? 1 : -1;
    }
    onMorphedChanged: updateHold()
    Component.onDestruction: {
        if (_holding)
            NotificationService.holds -= 1;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    property string timeText: Qt.formatDateTime(clock.date, "dd - hh:mm")

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        radius: root.morphed ? 10 : 5
        clip: true
        Behavior on radius {
            NumberAnimation {
                duration: 280
            }
        }

        // border: white on hover, accent while morphed
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.color: root.morphed ? (hoverHandler.hovered ? root.accent : Theme.border) : Theme.text
            border.width: 1
            opacity: root.morphed ? 1 : (hoverHandler.hovered ? 0.35 : 0)
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theme.textBright
            opacity: !root.morphed && hoverHandler.hovered ? 0.06 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }

        // click the clock face to open/close the calendar popout,
        // or dismiss the notification card while morphed
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.morphed ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.toggleCenter();
                    return;
                }
                if (root.morphed) {
                    NotificationService.dismissCurrent();
                } else {
                    root.toggleCalendar();
                }
            }
        }

        // ---- clock face (pinned to the top strip so it doesn't drift while resizing) ----
        Text {
            id: label
            x: (parent.width - width) / 2
            y: (root.baseHeight - height) / 2
            text: root.timeText
            color: Theme.text
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 16
            font.weight: Font.Bold
            opacity: root.morphed ? 0 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }
        }

        // ---- card face ----
        Rectangle {
            width: parent.width / 3
            height: 3
            radius: 2
            color: root.accent
            opacity: root.morphed ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
            anchors {
                top: parent.top
                topMargin: 7
                horizontalCenter: parent.horizontalCenter
            }
        }

        NotificationContent {
            id: details
            notif: root.shown
            x: 12
            y: 18
            width: root.cardWidth - 24   // fixed, so text never re-wraps mid-animation
            opacity: root.morphed ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
        }

        // how many notifications are waiting behind the current one
        Text {
            visible: root.morphed && NotificationService.queuedCount > 0
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 4
                rightMargin: 10
            }
            text: "+" + NotificationService.queuedCount
            color: Theme.textMuted
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 10
        }

        HoverHandler {
            id: hoverHandler
            onHoveredChanged: root.updateHold()
        }
    }
}

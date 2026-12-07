import "../theme"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Fusion
import QtQuick.Effects
import Quickshell

// Styled to match the SilentSDDM "Silent" theme with the Nord preset.
Rectangle {
    id: root
    required property LockContext context

    // Silent / Nord palette
    readonly property color bg: Theme.background
    readonly property color fg: Theme.nordText
    readonly property color surface: Theme.surfaceAlt
    readonly property color accent: Theme.nordAccent
    readonly property color accentContent: Theme.background
    readonly property color error: Theme.nordError

    readonly property string fontFamily: "Red Hat Display"
    readonly property string iconPath: "/usr/share/sddm/themes/silent/icons/"
    readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME") || "User"
    readonly property int avatarSize: 120
    readonly property int fieldHeight: 44
    readonly property real bottomPad: height / 10

    // /var/lib/AccountsService/icons -> /usr/share/sddm/faces -> theme default
    property int avatarStage: 0

    function updateAvatarSource() {
        const user = root.userName;
        if (root.avatarStage === 0)
            faceImage.source = "file:///var/lib/AccountsService/icons/" + user;
        else if (root.avatarStage === 1)
            faceImage.source = "file:///usr/share/sddm/faces/" + user + ".face.icon";
        else
            faceImage.source = "file://" + root.iconPath + "user-default.svg";
    }

    Component.onCompleted: updateAvatarSource()

    property var now: new Date()

    color: bg
    focus: true

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

    // ---------------------------------------------------------------- lock view
    Item {
        id: lockView
        anchors.fill: parent
        opacity: root.context.pamActivated ? 0 : 1
        visible: opacity > 0.01
        enabled: !root.context.pamActivated

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: -15

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.now.toLocaleString(Qt.locale("en_US"), "hh:mm")
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: 104
                font.weight: 900
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.now.toLocaleString(Qt.locale("en_US"), "dddd, MMMM dd, yyyy")
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: 21
                font.weight: 600
            }
        }

        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.bottomPad
            spacing: 0

            Item {
                Layout.alignment: Qt.AlignHCenter
                width: 20
                height: 20

                Image {
                    id: enterIcon
                    anchors.fill: parent
                    source: "file://" + root.iconPath + "enter.svg"
                    sourceSize: Qt.size(width, height)
                    fillMode: Image.PreserveAspectFit
                    visible: false
                }

                MultiEffect {
                    anchors.fill: enterIcon
                    source: enterIcon
                    colorization: 1
                    colorizationColor: root.fg
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Press any key"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: 17
                font.weight: 400
            }
        }
    }

    // --------------------------------------------------------------- login view
    Item {
        id: loginView
        anchors.fill: parent
        opacity: root.context.pamActivated ? 1 : 0
        visible: opacity > 0.01
        enabled: root.context.pamActivated

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }

        ColumnLayout {
            id: loginColumn
            anchors.centerIn: parent
            spacing: 10
            transformOrigin: Item.Center
            scale: root.context.pamActivated ? 1.0 : 0.5

            Behavior on scale {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutQuad
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: root.avatarSize
                implicitHeight: root.avatarSize
                radius: width / 2
                color: root.surface
                clip: true

                Image {
                    id: faceImage
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    visible: false

                    onStatusChanged: {
                        if (status === Image.Error && root.avatarStage < 2) {
                            root.avatarStage++;
                            root.updateAvatarSource();
                        }
                    }
                }

                Item {
                    id: avatarMask
                    width: faceImage.width
                    height: faceImage.width
                    layer.enabled: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                    }
                }

                MultiEffect {
                    anchors.fill: faceImage
                    source: faceImage
                    maskEnabled: true
                    maskSource: avatarMask
                    maskSpreadAtMin: 1.0
                    maskThresholdMin: 0.5
                    maskThresholdMax: 1.0
                    colorization: root.avatarStage >= 2 ? 1 : 0
                    colorizationColor: root.fg
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.userName
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: 23
                font.weight: 700
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 5
                visible: root.context.pamActivated && !root.context.unlockInProgress && (root.context.pamResponseRequired || root.context.showFailure || !root.context.isFingerprintPrompt)

                TextField {
                    id: passwordBox
                    implicitWidth: 280
                    implicitHeight: root.fieldHeight
                    leftPadding: 14
                    rightPadding: 14
                    placeholderText: "Password"
                    placeholderTextColor: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.55)
                    color: root.fg
                    font.family: root.fontFamily
                    font.pixelSize: 17
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    inputMethodHints: Qt.ImhSensitiveData
                    selectByMouse: true
                    verticalAlignment: TextInput.AlignVCenter
                    enabled: root.context.pamActivated && !root.context.unlockInProgress
                    focus: visible && enabled

                    background: Rectangle {
                        color: root.surface
                        radius: 10
                        border.width: passwordBox.activeFocus ? 2 : 0
                        border.color: root.accent

                        Behavior on border.width {
                            NumberAnimation {
                                duration: 120
                            }
                        }
                    }

                    onTextChanged: root.context.currentText = text
                    onAccepted: root.submit()

                    onActiveFocusChanged: {
                        if (!activeFocus && visible && root.context.pamResponseRequired)
                            Qt.callLater(forceActiveFocus);
                    }

                    Connections {
                        target: root.context

                        function onCurrentTextChanged() {
                            passwordBox.text = root.context.currentText;
                        }
                    }

                    Connections {
                        target: root.context

                        function onPamActivatedChanged() {
                            if (!root.context.pamActivated)
                                passwordBox.text = "";
                        }
                    }

                    Connections {
                        target: root.context

                        function onPamResponseRequiredChanged() {
                            if (root.context.pamResponseRequired)
                                passwordBox.forceActiveFocus();
                        }
                    }
                }

                Rectangle {
                    id: loginButton
                    implicitWidth: root.fieldHeight
                    implicitHeight: root.fieldHeight
                    radius: 10
                    color: loginMouse.containsMouse ? root.accent : root.surface

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    Image {
                        id: arrowIcon
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        source: "file://" + root.iconPath + "arrow-right.svg"
                        sourceSize: Qt.size(width, height)
                        fillMode: Image.PreserveAspectFit
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: arrowIcon
                        source: arrowIcon
                        colorization: 1
                        colorizationColor: loginMouse.containsMouse ? root.accentContent : root.accent

                        Behavior on colorizationColor {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    MouseArea {
                        id: loginMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.submit()
                    }
                }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 5
                visible: root.context.pamActivated && root.context.unlockInProgress

                Item {
                    width: 38
                    height: 38

                    RotationAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 1200
                        loops: Animation.Infinite
                        running: parent.visible
                    }

                    Image {
                        id: spinnerIcon
                        anchors.fill: parent
                        source: "file://" + root.iconPath + "spinner.svg"
                        sourceSize: Qt.size(width, height)
                        fillMode: Image.PreserveAspectFit
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: spinnerIcon
                        source: spinnerIcon
                        colorization: 1
                        colorizationColor: root.fg
                    }
                }

                Text {
                    height: 38
                    verticalAlignment: Text.AlignVCenter
                    text: "Logging in"
                    color: root.fg
                    font.family: root.fontFamily
                    font.pixelSize: 19
                    font.weight: 600
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 520
                visible: text !== ""
                text: {
                    if (root.context.showFailure)
                        return "Login failed";
                    if (root.context.pamMessage && root.context.pamMessage.length > 0 && (root.context.pamMessageIsError || !root.context.pamResponseRequired))
                        return root.context.pamMessage;
                    return "";
                }
                color: (root.context.showFailure || root.context.pamMessageIsError) ? root.error : root.fg
                font.family: root.fontFamily
                font.pixelSize: 15
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
        }

        // Return to the lock screen
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 100
            width: 30
            height: 30
            radius: 10
            color: cancelMouse.containsMouse ? root.accent : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: cancelMouse.containsMouse ? root.accentContent : root.fg
                font.family: root.fontFamily
                font.pixelSize: 18
                font.weight: 600
            }

            MouseArea {
                id: cancelMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.context.cancelPam()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: !root.context.pamActivated
        onClicked: root.context.requestUnlock()
    }

    Keys.onPressed: event => {
        if (!root.context.pamActivated)
            root.context.requestUnlock();
    }

    Keys.onEscapePressed: {
        if (root.context.pamActivated)
            root.context.cancelPam();
    }

    Connections {
        target: root.context

        function onPamActivatedChanged() {
            if (!root.context.pamActivated)
                root.forceActiveFocus();
        }
    }

    function submit() {
        if (!root.context.pamActivated)
            return;
        if (root.context.pamResponseRequired)
            root.context.respondToPam(passwordBox.text);
        else
            root.context.tryUnlock();
    }
}

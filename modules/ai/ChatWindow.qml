pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Io
import "logic.js" as Logic

Item {
    id: root
    property string modelName: "gemma4:e2b"
    property string ollamaUrl: "http://127.0.0.1:11434/api/chat"
    property bool waitingForResponse: false
    property bool recording: false
    property bool transcribing: false
    property string transcriptionError: ""
    property var availableModels: []
    readonly property string speechScript: Qt.resolvedUrl("speech.sh").toString().replace("file://", "")
    readonly property string micRawPath: "/tmp/quickshell-ai-mic.raw"
    signal escapePressed

    Component.onCompleted: fetchModels()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.escapePressed();
            event.accepted = true;
        }
    }

    ListModel {
        id: chatModel
    }

    function fetchModels() {
        Logic.fetchModels(root);
    }
    function clearChat() {
        Logic.clearChat(chatModel);
    }
    function focusInput() {
        Logic.focusInput(inputField);
    }
    function parseSegments(msgText) {
        return Logic.parseSegments(msgText);
    }
    function buildHistory() {
        return Logic.buildHistory(chatModel);
    }
    function sendMessage(userText) {
        Logic.sendMessage(userText, root, chatModel, inputField);
    }
    function toggleRecording() {
        if (root.recording)
            root.stopRecording();
        else
            root.startRecording();
    }
    function startRecording() {
        if (root.recording || root.transcribing || root.waitingForResponse)
            return;
        root.transcriptionError = "";
        root.recording = true;
        recordTimeout.restart();
        recordProcess.running = true;
    }
    function stopRecording() {
        if (!root.recording)
            return;
        root.recording = false;
        recordTimeout.stop();
        recordProcess.running = false;
    }
    function transcribeRecording() {
        root.transcribing = true;
        transcribeProcess.running = true;
    }
    function insertTranscript(text) {
        const transcript = text.trim();
        if (transcript.length === 0) {
            root.transcriptionError = "No speech detected.";
            return;
        }
        root.transcriptionError = "";
        let current = inputField.text;
        if (current.length > 0 && !/\s$/.test(current))
            current += " ";
        inputField.text = current + transcript;
        inputField.cursorPosition = inputField.text.length;
        inputField.forceActiveFocus();
    }

    // Microphone capture and transcription. Recording stops after a minute
    // as a safety net, then speech.sh turns the raw PCM into text.
    Timer {
        id: recordTimeout
        interval: 60000
        repeat: false
        onTriggered: root.stopRecording()
    }

    Process {
        id: recordProcess
        command: ["sh", root.speechScript, "record", root.micRawPath]
        stderr: StdioCollector {
            id: recordError
        }
        onExited: (exitCode, exitStatus) => {
            const wasRecording = root.recording;
            root.recording = false;
            recordTimeout.stop();
            if (wasRecording) {
                const message = recordError.text.trim();
                root.transcriptionError = message.length > 0 ? message : "Microphone stopped unexpectedly.";
                return;
            }
            if (exitCode !== 0) {
                const message = recordError.text.trim();
                root.transcriptionError = message.length > 0 ? message : "Could not access the microphone.";
                return;
            }
            root.transcribeRecording();
        }
    }

    Process {
        id: transcribeProcess
        command: ["sh", root.speechScript, "transcribe", root.micRawPath]
        stdout: StdioCollector {
            id: transcribeOutput
            waitForEnd: true
        }
        stderr: StdioCollector {
            id: transcribeError
            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => {
            root.transcribing = false;
            if (exitCode === 0) {
                root.insertTranscript(transcribeOutput.text);
            } else {
                const message = transcribeError.text.trim();
                root.transcriptionError = message.length > 0 ? message : "Transcription failed (exit " + exitCode + ").";
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true

            ComboBox {
                id: modelSelector
                Layout.preferredWidth: 200
                Layout.preferredHeight: 28
                model: root.availableModels
                currentIndex: root.availableModels.indexOf(root.modelName)
                onActivated: root.modelName = root.availableModels[currentIndex]

                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15

                contentItem: Text {
                    text: modelSelector.displayText
                    color: "#eeeeee"
                    font: modelSelector.font
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: 8
                    elide: Text.ElideRight
                }

                background: Rectangle {
                    color: "#1e1f20"
                    radius: 7
                    border.color: "#3a3a3a"
                    border.width: 1
                }

                popup: Popup {
                    y: modelSelector.height + 4
                    width: modelSelector.width
                    implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
                    padding: 4

                    contentItem: ListView {
                        clip: true
                        implicitHeight: contentHeight
                        model: modelSelector.popup.visible ? modelSelector.delegateModel : null

                        ScrollIndicator.vertical: ScrollIndicator {}
                    }

                    background: Rectangle {
                        color: "#1e1f20"
                        radius: 7
                        border.color: "#3a3a3a"
                        border.width: 1
                    }
                }

                delegate: ItemDelegate {
                    id: delegateItem
                    required property var modelData
                    required property int index

                    width: modelSelector.width
                    contentItem: Text {
                        text: delegateItem.modelData
                        color: "#eeeeee"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 8
                    }
                    highlighted: modelSelector.highlightedIndex === delegateItem.index
                    background: Rectangle {
                        color: delegateItem.highlighted ? "#2a2a2a" : "transparent"
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            RoundButton {
                id: clearButton
                implicitWidth: 32
                implicitHeight: 32
                onClicked: root.clearChat()

                HoverHandler {
                    id: hoverHandler
                }

                contentItem: Item {
                    anchors.fill: parent

                    Item {
                        id: iconWrapper
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        scale: hoverHandler.hovered ? 1.1 : 1.0

                        Behavior on scale {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutBack
                            }
                        }

                        Image {
                            id: clearIconSource
                            anchors.fill: parent
                            source: "../bar/sources/svgs/clearBrush.svg"
                            sourceSize.width: 16
                            sourceSize.height: 16
                            fillMode: Image.PreserveAspectFit
                            visible: false
                            cache: false
                        }

                        MultiEffect {
                            anchors.fill: clearIconSource
                            source: clearIconSource
                            colorization: 1.0
                            colorizationColor: "#eeeeee"
                        }
                    }
                }
                background: Rectangle {
                    radius: width / 2
                    color: clearButton.hovered ? "#2a2a2a" : "transparent"
                    border.color: "#3a3a3a"
                    border.width: 1

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 150
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: true
                }
            }
        }

        ListView {
            id: chatView
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: chatModel
            spacing: 6
            clip: true

            // Follow the newest content as it streams in. The content height
            // becomes an estimate once the growing message pushes earlier
            // delegates out of the cache, so measure the distance from the
            // last delegate instead of relying on contentHeight.
            property bool followOutput: true

            function distanceToBottom() {
                const last = itemAtIndex(count - 1);
                if (last === null)
                    return Infinity;
                return (last.y + last.height) - (contentY + height);
            }

            // Sending or receiving a message always snaps to the bottom.
            onCountChanged: {
                followOutput = true;
                Qt.callLater(() => chatView.positionViewAtEnd());
            }
            onContentHeightChanged: {
                if (followOutput)
                    Qt.callLater(() => chatView.positionViewAtEnd());
            }

            // Let the user scroll up to read older messages mid-stream, and
            // resume following once they come back to the bottom.
            onMovementStarted: followOutput = false
            onMovementEnded: followOutput = distanceToBottom() <= 4

            delegate: Item {
                id: messageItem
                required property string msgRole
                required property string msgText
                required property bool msgDone
                width: chatView.width
                height: bubble.height + 8

                Rectangle {
                    id: bubble
                    width: Math.min(bubbleContent.implicitWidth + 16, chatView.width * 0.9)
                    height: bubbleContent.implicitHeight + 16
                    anchors.right: messageItem.msgRole === "user" ? parent.right : undefined
                    anchors.left: messageItem.msgRole === "user" ? undefined : parent.left
                    radius: 10
                    color: messageItem.msgRole === "user" ? "#8caaee" : "#1c1c1c"

                    Loader {
                        id: bubbleContent
                        anchors.fill: parent
                        anchors.margins: 8
                        sourceComponent: !messageItem.msgDone && messageItem.msgText === "" ? thinkingComponent : messageItem.msgDone ? formattedComponent : plainComponent
                    }

                    Component {
                        id: thinkingComponent
                        Item {
                            id: thinkingDots
                            implicitWidth: 30
                            implicitHeight: 20

                            readonly property real dotSize: 6
                            readonly property real baseY: implicitHeight / 2 - dotSize / 2

                            property real offset0: 0
                            property real offset1: 0
                            property real offset2: 0

                            Rectangle {
                                x: 2
                                y: thinkingDots.baseY + thinkingDots.offset0
                                width: thinkingDots.dotSize
                                height: thinkingDots.dotSize
                                radius: thinkingDots.dotSize / 2
                                color: "#eeeeee"
                            }
                            Rectangle {
                                x: 12
                                y: thinkingDots.baseY + thinkingDots.offset1
                                width: thinkingDots.dotSize
                                height: thinkingDots.dotSize
                                radius: thinkingDots.dotSize / 2
                                color: "#eeeeee"
                            }
                            Rectangle {
                                x: 22
                                y: thinkingDots.baseY + thinkingDots.offset2
                                width: thinkingDots.dotSize
                                height: thinkingDots.dotSize
                                radius: thinkingDots.dotSize / 2
                                color: "#eeeeee"
                            }

                            SequentialAnimation on offset0 {
                                loops: Animation.Infinite
                                PropertyAnimation {
                                    to: -6
                                    duration: 300
                                    easing.type: Easing.OutQuad
                                }
                                PropertyAnimation {
                                    to: 0
                                    duration: 300
                                    easing.type: Easing.InQuad
                                }
                                PauseAnimation {
                                    duration: 400
                                }
                            }

                            SequentialAnimation on offset1 {
                                loops: Animation.Infinite
                                PauseAnimation {
                                    duration: 200
                                }
                                PropertyAnimation {
                                    to: -6
                                    duration: 300
                                    easing.type: Easing.OutQuad
                                }
                                PropertyAnimation {
                                    to: 0
                                    duration: 300
                                    easing.type: Easing.InQuad
                                }
                                PauseAnimation {
                                    duration: 200
                                }
                            }

                            SequentialAnimation on offset2 {
                                loops: Animation.Infinite
                                PauseAnimation {
                                    duration: 400
                                }
                                PropertyAnimation {
                                    to: -6
                                    duration: 300
                                    easing.type: Easing.OutQuad
                                }
                                PropertyAnimation {
                                    to: 0
                                    duration: 300
                                    easing.type: Easing.InQuad
                                }
                            }
                        }
                    }

                    Component {
                        id: plainComponent
                        Text {
                            width: Math.min(implicitWidth, chatView.width * 0.75)
                            text: messageItem.msgText
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            color: messageItem.msgRole === "user" ? "#101010" : "#eeeeee"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                        }
                    }

                    Component {
                        id: formattedComponent
                        Column {
                            id: contentColumn
                            spacing: 6

                            Repeater {
                                model: root.parseSegments(messageItem.msgText)

                                delegate: Loader {
                                    id: segmentLoader
                                    required property var modelData
                                    sourceComponent: modelData.type === "code" ? codeBlockComponent : textComponent

                                    property var segmentData: modelData

                                    Component {
                                        id: textComponent
                                        Text {
                                            width: Math.min(implicitWidth, chatView.width * 0.75)
                                            text: segmentLoader.segmentData.content
                                            textFormat: Text.MarkdownText
                                            wrapMode: Text.Wrap
                                            color: messageItem.msgRole === "user" ? "#101010" : "#eeeeee"
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 15
                                        }
                                    }

                                    Component {
                                        id: codeBlockComponent
                                        Rectangle {
                                            width: codeText.implicitWidth + 20
                                            height: codeText.implicitHeight + 20
                                            radius: 6
                                            color: "#0d0d0d"
                                            border.color: "#333333"
                                            border.width: 1

                                            Text {
                                                id: codeText
                                                anchors.margins: 10
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                width: Math.min(implicitWidth, chatView.width * 0.75) - 20
                                                text: segmentLoader.segmentData.content
                                                wrapMode: Text.Wrap
                                                color: "#a6e3a1"
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 13
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            TextField {
                id: inputField
                Layout.fillWidth: true
                placeholderText: "Ask anything..."
                color: "#eeeeee"
                placeholderTextColor: "#888888"
                padding: 10
                rightPadding: 40
                font.family: "JetBrainsMono Nerd Font"
                background: Rectangle {
                    color: "#1e1f20"
                    radius: 7
                }
                onAccepted: {
                    root.sendMessage(text);
                    text = "";
                }

                RoundButton {
                    id: micButton
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 28
                    implicitHeight: 28
                    focusPolicy: Qt.NoFocus
                    enabled: !root.waitingForResponse && !root.transcribing
                    opacity: enabled ? 1.0 : 0.4
                    onClicked: root.toggleRecording()

                    HoverHandler {
                        id: micHoverHandler
                    }

                    contentItem: Text {
                        text: "\uf130"
                        color: root.recording ? "#e06c75" : "#eeeeee"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        scale: (micHoverHandler.hovered || root.recording) && micButton.enabled ? 1.15 : 1.0

                        Behavior on scale {
                            NumberAnimation {
                                duration: 150
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    background: Rectangle {
                        radius: width / 2
                        color: root.recording ? Qt.rgba(0.878, 0.424, 0.459, 0.18)
                            : micHoverHandler.hovered && micButton.enabled ? Qt.rgba(1, 1, 1, 0.08)
                            : "transparent"

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: parent.height
                        radius: width / 2
                        color: "transparent"
                        border.color: Qt.rgba(0.878, 0.424, 0.459, 0.6)
                        border.width: 1
                        visible: root.recording

                        SequentialAnimation on scale {
                            running: root.recording
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: 1.0
                                to: 1.4
                                duration: 700
                                easing.type: Easing.OutCubic
                            }
                        }

                        SequentialAnimation on opacity {
                            running: root.recording
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: 0.8
                                to: 0.0
                                duration: 700
                            }
                        }
                    }
                }
            }

            RoundButton {
                id: sendMessageButton
                text: ""
                implicitWidth: 40
                implicitHeight: 40
                font.pixelSize: 18
                enabled: !root.waitingForResponse
                rightPadding: 8
                onClicked: {
                    root.sendMessage(inputField.text);
                    inputField.text = "";
                }

                contentItem: Text {
                    text: ""
                    color: "#101010"
                    font: sendMessageButton.font
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    scale: sendButtonHover.containsMouse && sendMessageButton.enabled ? 1.25 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                background: Rectangle {
                    radius: width / 2
                    color: "#EEEEEE"
                }

                MouseArea {
                    id: sendButtonHover
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: true
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.transcribing || root.transcriptionError.length > 0
            text: root.transcribing ? "Transcribing…" : root.transcriptionError
            color: root.transcribing ? "#888888" : "#e06c75"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
}

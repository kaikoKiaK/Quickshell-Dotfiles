import Quickshell
import QtQuick
import Quickshell.Io
import "./components"
import "../animations"

PanelWindow {
    id: root
    required property ShellScreen targetScreen
    required property int barHeight
    required property var monitorsWidget

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + monitorsPopout.height + monitorsPopout.border.width * 2
    color: "transparent"
    exclusiveZone: 0

    readonly property bool open: root.monitorsWidget.showMonitors
    property real progress: open ? 1 : 0
    Behavior on progress {
        Anim {
            type: Anim.FastSpatial
        }
    }

    // Keep the layer surface mapped even while the popup is closed. Creating
    // and first-painting it on open costs several hundred milliseconds, which
    // made the popup feel unresponsive. The mask keeps the window click-through
    // while hidden and limits input to the popup card while visible.
    visible: true
    mask: Region {
        item: (root.open || root.progress > 0) ? monitorsPopout : null
    }

    property var monitors: []
    property int selectedMonitor: -1
    property int brightness: 100
    property int temperature: 6500
    property int volume: 100
    property string activeInput: ""
    readonly property string currentBus: (root.selectedMonitor >= 0 && root.selectedMonitor < root.monitors.length) ? root.monitors[root.selectedMonitor].bus : ""

    // Detection state surfaced in the UI.
    property bool detecting: false
    property string detectError: ""
    property int detectAttempt: 0

    // Polling is paused briefly after a commit so a read that is still in
    // flight can't overwrite the value the user just chose.
    property bool adjusting: false

    ColorUtils {
        id: colors
    }

    property bool popoutHovered: false
    property bool comboOpen: false

    function refreshPopupHover() {
        root.monitorsWidget.popupHovered = root.popoutHovered || root.comboOpen;
    }

    readonly property int activeInputIndex: (function () {
            if (root.selectedMonitor < 0 || root.selectedMonitor >= root.monitors.length)
                return -1;
            const inputs = root.monitors[root.selectedMonitor].inputs;
            for (let i = 0; i < inputs.length; i++) {
                if (inputs[i].hex.toLowerCase() === root.activeInput.toLowerCase())
                    return i;
            }
            return -1;
        })()

    function detectMonitors(manual) {
        if (monitorReader.running)
            return;
        retryTimer.stop();
        if (manual)
            root.detectAttempt = 0;
        root.detectError = "";
        root.detecting = true;
        monitorReader._monitors = [];
        monitorReader.running = true;
    }

    function refresh() {
        root.detectMonitors(true);
        tempReader.running = true;
        if (root.selectedMonitor >= 0)
            Qt.callLater(root.pollMonitor);
    }

    function pollMonitor() {
        if (root.adjusting || brightnessSetter.running || volumeSetter.running || inputSetter.running || root.currentBus === "")
            return;
        vcpReader.start();
    }

    function holdPolling() {
        root.adjusting = true;
        pollPause.restart();
    }

    // ddcutil's --brief output is one line per VCP code:
    //   continuous:     VCP 10 C 100 100
    //   non-continuous: VCP 60 SNC x0f
    //   complex:        VCP 62 CNC x00 x64 x00 x64
    // The current value is the second field for continuous codes and the last
    // field for all others.
    function vcpCurrentValue(parts) {
        if (parts[2] === "C" && parts.length >= 4)
            return parseInt(parts[3], 10);

        const last = parts[parts.length - 1];
        if (last.charAt(0) === "x")
            return parseInt(last.substring(1), 16);
        return parseInt(last, 10);
    }

    function applyVcpLine(line) {
        const parts = line.trim().split(/\s+/);
        if (parts.length < 3 || parts[0] !== "VCP")
            return;

        const code = parts[1].toLowerCase();
        const value = root.vcpCurrentValue(parts);

        if (isNaN(value))
            return;

        if (code === "10" && !root.adjusting) {
            root.brightness = Math.max(0, Math.min(100, value));
        } else if (code === "62" && !root.adjusting) {
            root.volume = Math.max(0, Math.min(100, value));
        } else if (code === "60" && !root.adjusting) {
            let hex = value.toString(16);
            if (hex.length < 2)
                hex = "0" + hex;
            root.activeInput = hex;
        }
    }

    function handleOpened() {
        if (root.monitors.length === 0 || root.detectError.length > 0)
            root.detectMonitors(false);
        else
            Qt.callLater(root.pollMonitor);
        tempReader.running = true;
    }

    Component.onCompleted: {
        // Preload the monitor list so the first click opens with data already
        // present. Detection on open remains as a fallback for early clicks
        // and for monitors connected later.
        root.detectMonitors(false);
        tempReader.running = true;
        if (root.open)
            root.handleOpened();
    }

    onOpenChanged: if (root.open)
        root.handleOpened()

    onSelectedMonitorChanged: {
        // Never show the previous monitor's values while the new one loads.
        root.brightness = 100;
        root.volume = 100;
        root.activeInput = "";

        brightnessSetter.reset();
        volumeSetter.reset();
        inputSetter.reset();

        monitorsCombo.currentIndex = root.selectedMonitor;
        inputsCombo.currentIndex = root.activeInputIndex;

        if (root.selectedMonitor >= 0)
            Qt.callLater(root.pollMonitor);
    }

    onActiveInputIndexChanged: inputsCombo.currentIndex = root.activeInputIndex

    Timer {
        id: pollPause
        interval: 1200
        repeat: false
        onTriggered: root.adjusting = false
    }

    Timer {
        id: pollTimer
        interval: 3000
        repeat: true
        running: root.open && root.selectedMonitor >= 0
        onTriggered: root.pollMonitor()
    }

    // Retry detection with a short exponential backoff instead of silently
    // giving up after the first attempt.
    Timer {
        id: retryTimer
        repeat: false
        onTriggered: if (root.open)
            root.detectMonitors(false)
    }

    Process {
        id: monitorReader
        command: ["sh", Quickshell.shellPath("modules/bar/popouts/scripts/get-monitors.sh")]

        property var _monitors: []

        stdout: SplitParser {
            onRead: function (line) {
                if (line.length === 0)
                    return;

                // Tab separated values keep monitor names containing "|" intact.
                const firstTab = line.indexOf("\t");
                if (firstTab < 0)
                    return;

                const kind = line.substring(0, firstTab);
                const rest = line.substring(firstTab + 1);

                if (kind === "input") {
                    const busTab = rest.indexOf("\t");
                    if (busTab < 0)
                        return;
                    const bus = rest.substring(0, busTab);
                    const afterBus = rest.substring(busTab + 1);
                    const hexTab = afterBus.indexOf("\t");
                    if (hexTab < 0)
                        return;

                    const hex = afterBus.substring(0, hexTab).toLowerCase();
                    const name = afterBus.substring(hexTab + 1);

                    for (let i = 0; i < monitorReader._monitors.length; i++) {
                        if (monitorReader._monitors[i].bus === bus) {
                            monitorReader._monitors[i].inputs.push({
                                hex: hex,
                                name: name
                            });
                            break;
                        }
                    }
                } else {
                    monitorReader._monitors.push({
                        bus: kind,
                        name: rest,
                        inputs: []
                    });
                }
            }
        }

        stderr: StdioCollector {
            id: monitorError
            waitForEnd: true
        }

        onRunningChanged: {
            if (running)
                _monitors = [];
        }

        onExited: function (exitCode) {
            root.detecting = false;

            if (exitCode !== 0) {
                const message = monitorError.text.trim().split("\n")[0];
                root.detectError = message.length > 0 ? message : "Monitor detection failed (exit " + exitCode + ").";
                if (root.open && root.detectAttempt < 3) {
                    retryTimer.interval = 1000 * Math.pow(2, root.detectAttempt);
                    root.detectAttempt += 1;
                    retryTimer.restart();
                }
                return;
            }

            const previousBus = root.currentBus;
            root.detectAttempt = 0;
            retryTimer.stop();
            root.monitors = _monitors;

            // Keep the selection on the same physical monitor when possible.
            let nextIndex = -1;
            for (let i = 0; i < root.monitors.length; i++) {
                if (root.monitors[i].bus === previousBus) {
                    nextIndex = i;
                    break;
                }
            }
            if (nextIndex < 0)
                nextIndex = root.monitors.length > 0 ? 0 : -1;

            if (nextIndex !== root.selectedMonitor)
                root.selectedMonitor = nextIndex;
            else if (nextIndex >= 0)
                Qt.callLater(root.pollMonitor);

            // The model was replaced above; make sure the controls stay on the
            // same entries even when the selected index itself didn't change.
            monitorsCombo.currentIndex = root.selectedMonitor;
            inputsCombo.currentIndex = root.activeInputIndex;
        }
    }

    // One read for brightness, volume and input source instead of three
    // separate ddcutil/shell pipelines per poll.
    Process {
        id: vcpReader
        property string bus: ""

        stdout: SplitParser {
            onRead: function (line) {
                if (vcpReader.bus !== root.currentBus)
                    return;
                root.applyVcpLine(line);
            }
        }

        stderr: StdioCollector {
            waitForEnd: true
        }

        function start() {
            if (root.currentBus === "" || running)
                return;
            bus = root.currentBus;
            command = ["ddcutil", "--bus=" + bus, "getvcp", "10", "0x62", "60", "--brief"];
            running = true;
        }

        onExited: function (exitCode) {
            // A read for the previous monitor may still have been running when
            // the selection changed; fetch the new monitor's values now.
            if (root.open && root.selectedMonitor >= 0 && bus !== root.currentBus)
                Qt.callLater(root.pollMonitor);
        }
    }

    Process {
        id: brightnessSetter
        property int pending: -1
        property int applied: -1
        property string bus: ""

        function reset() {
            pending = -1;
            applied = -1;
        }

        function request(value) {
            pending = value;
            flush();
        }

        function flush() {
            if (running || pending < 0 || pending === applied || root.currentBus === "")
                return;
            bus = root.currentBus;
            applied = pending;
            command = ["ddcutil", "--bus=" + bus, "setvcp", "10", String(pending)];
            running = true;
        }

        onExited: function (exitCode) {
            if (pending >= 0 && pending !== applied)
                Qt.callLater(flush);
        }
    }

    Process {
        id: volumeSetter
        property int pending: -1
        property int applied: -1
        property string bus: ""

        function reset() {
            pending = -1;
            applied = -1;
        }

        function request(value) {
            pending = value;
            flush();
        }

        function flush() {
            if (running || pending < 0 || pending === applied || root.currentBus === "")
                return;
            bus = root.currentBus;
            applied = pending;
            command = ["ddcutil", "--bus=" + bus, "setvcp", "0x62", String(pending)];
            running = true;
        }

        onExited: function (exitCode) {
            if (pending >= 0 && pending !== applied)
                Qt.callLater(flush);
        }
    }

    Process {
        id: inputSetter
        property string pending: ""
        property string applied: ""
        property string bus: ""

        function reset() {
            pending = "";
            applied = "";
        }

        function request(hex) {
            pending = hex;
            flush();
        }

        function flush() {
            if (running || pending === "" || pending === applied || root.currentBus === "")
                return;
            bus = root.currentBus;
            applied = pending;
            command = ["ddcutil", "--bus=" + bus, "setvcp", "60", "0x" + pending];
            running = true;
        }

        onExited: function (exitCode) {
            if (pending !== "" && pending !== applied)
                Qt.callLater(flush);
        }
    }

    Process {
        id: tempSetter
        property int pending: -1
        property int applied: -1

        function request(value) {
            pending = value;
            flush();
        }

        function flush() {
            if (running || pending < 0 || pending === applied)
                return;
            applied = pending;
            command = ["hyprctl", "hyprsunset", "temperature", String(pending)];
            running = true;
        }

        onExited: function (exitCode) {
            if (pending !== applied)
                Qt.callLater(flush);
        }
    }

    Process {
        id: tempReader
        command: ["hyprctl", "hyprsunset", "temperature"]

        stdout: StdioCollector {
            id: tempOutput
            waitForEnd: true
        }

        onExited: function (exitCode) {
            if (exitCode !== 0 || root.adjusting)
                return;
            const value = parseInt(tempOutput.text.trim(), 10);
            if (!isNaN(value))
                root.temperature = Math.max(2500, Math.min(6500, value));
        }
    }

    // Debounce slider commits so a drag doesn't spawn a process per pixel.
    Timer {
        id: brightnessDebounce
        interval: 150
        onTriggered: brightnessSetter.request(root.brightness)
    }

    Timer {
        id: volumeDebounce
        interval: 150
        onTriggered: volumeSetter.request(root.volume)
    }

    Timer {
        id: temperatureDebounce
        interval: 150
        onTriggered: tempSetter.request(root.temperature)
    }

    Rectangle {
        id: monitorsPopout
        width: 500
        height: contentColumn.implicitHeight + contentColumn.anchors.topMargin + contentColumn.anchors.bottomMargin
        y: 0
        anchors.left: parent.left
        anchors.leftMargin: 10
        radius: 8
        color: "#101010"
        border.color: "#2a2a2a"
        border.width: 1
        transformOrigin: Item.TopLeft

        HoverHandler {
            onHoveredChanged: {
                root.popoutHovered = hovered;
                root.refreshPopupHover();
            }
        }

        scale: 0.94 + 0.06 * root.progress
        // Keep the card painted while closed (at a visually imperceptible
        // opacity) so the first open doesn't pay for shader/text warm-up.
        opacity: root.progress > 0 ? Math.min(1, root.progress * 3) : 0.002

        Column {
            id: contentColumn
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            anchors.topMargin: 22
            anchors.bottomMargin: 22
            spacing: 12

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Monitors"
                    color: "#eeeeee"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                Rectangle {
                    id: refreshButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    radius: 6
                    color: refreshArea.containsMouse && !root.detecting ? "#242424" : "transparent"
                    opacity: root.detecting ? 0.5 : 1

                    Text {
                        anchors.centerIn: parent
                        text: "\u27f3"
                        color: "#cccccc"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                    }

                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !root.detecting
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refresh()
                    }
                }
            }

            Row {
                spacing: 12

                Column {
                    width: 220
                    spacing: 6

                    Text {
                        text: "Monitor"
                        color: "#888888"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }

                    MonitorCombo {
                        id: monitorsCombo
                        model: root.monitors
                        placeholder: root.detecting ? "Detecting\u2026" : "No monitors"
                        display: function (modelData) {
                            return (modelData.name.split(":")[1] || modelData.name);
                        }
                        onActivated: {
                            root.selectedMonitor = currentIndex;
                            root.popoutHovered = true;
                            root.refreshPopupHover();
                        }
                        onPopupOpened: {
                            root.comboOpen = true;
                            root.refreshPopupHover();
                        }
                        onPopupClosed: {
                            root.comboOpen = false;
                            root.refreshPopupHover();
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.detecting || root.detectError.length > 0 || root.monitors.length === 0
                        text: root.detecting ? "Detecting monitors\u2026" : (root.detectError.length > 0 ? root.detectError : "No DDC monitors detected")
                        color: root.detectError.length > 0 ? "#f38ba8" : "#666666"
                        wrapMode: Text.Wrap
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }
                }

                Column {
                    width: 220
                    spacing: 6
                    opacity: root.currentBus !== "" ? 1 : 0.45

                    Text {
                        visible: root.selectedMonitor >= 0 && root.selectedMonitor < root.monitors.length && root.monitors[root.selectedMonitor].inputs.length > 0
                        text: "Input Source"
                        color: "#888888"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }

                    MonitorCombo {
                        id: inputsCombo
                        model: root.selectedMonitor >= 0 && root.selectedMonitor < root.monitors.length ? root.monitors[root.selectedMonitor].inputs : []
                        placeholder: "Select input"
                        enabled: root.currentBus !== ""
                        onActivated: {
                            const inputs = root.selectedMonitor >= 0 && root.selectedMonitor < root.monitors.length ? root.monitors[root.selectedMonitor].inputs : [];
                            if (currentIndex >= 0 && currentIndex < inputs.length) {
                                const inp = inputs[currentIndex];
                                root.activeInput = inp.hex;
                                root.holdPolling();
                                inputSetter.request(inp.hex);
                            }
                            root.popoutHovered = true;
                            root.refreshPopupHover();
                        }
                        onPopupOpened: {
                            root.comboOpen = true;
                            root.refreshPopupHover();
                        }
                        onPopupClosed: {
                            root.comboOpen = false;
                            root.refreshPopupHover();
                        }
                    }
                }
            }

            SliderBar {
                id: brightnessSlider
                title: "Brightness"
                from: 0
                to: 100
                suffix: "%"
                value: root.brightness
                fillColor: colors.brightnessColor(brightnessSlider.effectiveValue)
                enabled: root.currentBus !== ""
                opacity: enabled ? 1 : 0.45
                onCommitted: function (v) {
                    root.brightness = v;
                    root.holdPolling();
                    brightnessDebounce.restart();
                }
            }

            SliderBar {
                id: temperatureSlider
                title: "Temperature (all monitors)"
                from: 2500
                to: 6500
                suffix: "K"
                value: root.temperature
                fillColor: colors.tempColor(temperatureSlider.effectiveValue)
                onCommitted: function (v) {
                    root.temperature = v;
                    root.holdPolling();
                    temperatureDebounce.restart();
                }
            }

            SliderBar {
                id: volumeSlider
                title: "Volume"
                from: 0
                to: 100
                suffix: "%"
                value: root.volume
                fillColor: "#a6da95"
                enabled: root.currentBus !== ""
                opacity: enabled ? 1 : 0.45
                onCommitted: function (v) {
                    root.volume = v;
                    root.holdPolling();
                    volumeDebounce.restart();
                }
            }
        }
    }
}

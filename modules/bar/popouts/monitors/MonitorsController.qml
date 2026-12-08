import QtQuick
import Quickshell
import Quickshell.Io

// Owns monitor detection, DDC/hyprsunset polling, and the debounced writes
// behind the Monitors popout. The card only reads state and calls the commit
// helpers below.
Scope {
    id: controller

    required property bool open

    property var monitors: []
    property int selectedMonitor: -1
    property int brightness: 100
    property int temperature: 6500
    property int volume: 100
    property string activeInput: ""
    readonly property string currentBus: (controller.selectedMonitor >= 0 && controller.selectedMonitor < controller.monitors.length) ? controller.monitors[controller.selectedMonitor].bus : ""

    // Detection state surfaced in the UI.
    property bool detecting: false
    property string detectError: ""
    property int detectAttempt: 0

    // Polling is paused briefly after a commit so a read that is still in
    // flight can't overwrite the value the user just chose.
    property bool adjusting: false

    // Brightness and volume are global controls. Each poll takes the first
    // valid value reported for each code so the sliders don't depend on which
    // monitor is selected for input changes.
    property bool brightnessRead: false
    property bool volumeRead: false

    readonly property int activeInputIndex: (function () {
            if (controller.selectedMonitor < 0 || controller.selectedMonitor >= controller.monitors.length)
                return -1;
            const inputs = controller.monitors[controller.selectedMonitor].inputs;
            for (let i = 0; i < inputs.length; i++) {
                if (inputs[i].hex.toLowerCase() === controller.activeInput.toLowerCase())
                    return i;
            }
            return -1;
        })()

    function detectMonitors(manual) {
        if (monitorReader.running)
            return;
        retryTimer.stop();
        if (manual)
            controller.detectAttempt = 0;
        controller.detectError = "";
        controller.detecting = true;
        monitorReader._monitors = [];
        monitorReader.running = true;
    }

    function refresh() {
        controller.detectMonitors(true);
        tempReader.running = true;
        if (controller.monitors.length > 0)
            Qt.callLater(controller.pollMonitor);
    }

    function pollMonitor() {
        if (controller.adjusting || brightnessSetter.running || volumeSetter.running || inputSetter.running || controller.monitors.length === 0)
            return;
        vcpReader.start();
    }

    function holdPolling() {
        controller.adjusting = true;
        pollPause.restart();
    }

    function beginVcpRead() {
        controller.brightnessRead = false;
        controller.volumeRead = false;
    }

    // Read brightness and volume from every monitor, plus the input source
    // from the monitor currently selected in the combo.
    function vcpReadCommand() {
        const parts = [];
        for (let i = 0; i < controller.monitors.length; i++) {
            const bus = controller.monitors[i].bus;
            const codes = bus === controller.currentBus ? "10 0x62 60" : "10 0x62";
            parts.push("ddcutil --bus=" + bus + " getvcp " + codes + " --brief | awk -v b=" + bus + " '{ print b \"\\t\" $0 }'");
        }
        return ["sh", "-c", parts.join("; ")];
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

    function applyVcpLine(line, isSelected) {
        const parts = line.trim().split(/\s+/);
        if (parts.length < 3 || parts[0] !== "VCP")
            return;

        const code = parts[1].toLowerCase();
        const value = controller.vcpCurrentValue(parts);

        if (isNaN(value))
            return;

        if (code === "10" && !controller.adjusting && !controller.brightnessRead) {
            controller.brightness = Math.max(0, Math.min(100, value));
            controller.brightnessRead = true;
        } else if (code === "62" && !controller.adjusting && !controller.volumeRead) {
            controller.volume = Math.max(0, Math.min(100, value));
            controller.volumeRead = true;
        } else if (code === "60" && isSelected && !controller.adjusting) {
            let hex = value.toString(16);
            if (hex.length < 2)
                hex = "0" + hex;
            controller.activeInput = hex;
        }
    }

    function handleOpened() {
        if (controller.monitors.length === 0 || controller.detectError.length > 0)
            controller.detectMonitors(false);
        else
            Qt.callLater(controller.pollMonitor);
        tempReader.running = true;
    }

    function selectMonitor(index) {
        controller.selectedMonitor = index;
    }

    function playBrightnessEdgeSound(value) {
        if (value === 0) {
            cricketSound.running = false;
            Qt.callLater(() => cricketSound.running = true);
        } else if (value === 100) {
            birdSound.running = false;
            Qt.callLater(() => birdSound.running = true);
        }
    }

    function commitBrightness(value) {
        const previous = controller.brightness;
        controller.brightness = value;
        controller.holdPolling();
        brightnessDebounce.restart();
        if (value !== previous)
            controller.playBrightnessEdgeSound(value);
    }

    function commitVolume(value) {
        controller.volume = value;
        controller.holdPolling();
        volumeDebounce.restart();
    }

    function commitTemperature(value) {
        controller.temperature = value;
        controller.holdPolling();
        temperatureDebounce.restart();
    }

    function commitInput(hex) {
        controller.activeInput = hex;
        controller.holdPolling();
        inputSetter.request(hex);
    }

    Component.onCompleted: {
        // Preload the monitor list so the first click opens with data already
        // present. Detection on open remains as a fallback for early clicks
        // and for monitors connected later.
        controller.detectMonitors(false);
        tempReader.running = true;
        if (controller.open)
            controller.handleOpened();
    }

    onOpenChanged: if (controller.open)
        controller.handleOpened()

    onSelectedMonitorChanged: {
        // The combo only selects which monitor's input is being changed.
        // Brightness and volume stay global, so only reset the input state.
        controller.activeInput = "";
        inputSetter.reset();

        if (controller.selectedMonitor >= 0)
            Qt.callLater(controller.pollMonitor);
    }

    Timer {
        id: pollPause
        interval: 1200
        repeat: false
        onTriggered: controller.adjusting = false
    }

    Timer {
        id: pollTimer
        interval: 3000
        repeat: true
        running: controller.open && controller.monitors.length > 0
        onTriggered: controller.pollMonitor()
    }

    // Retry detection with a short exponential backoff instead of silently
    // giving up after the first attempt.
    Timer {
        id: retryTimer
        repeat: false
        onTriggered: if (controller.open)
            controller.detectMonitors(false)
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
            controller.detecting = false;

            if (exitCode !== 0) {
                const message = monitorError.text.trim().split("\n")[0];
                controller.detectError = message.length > 0 ? message : "Monitor detection failed (exit " + exitCode + ").";
                if (controller.open && controller.detectAttempt < 3) {
                    retryTimer.interval = 1000 * Math.pow(2, controller.detectAttempt);
                    controller.detectAttempt += 1;
                    retryTimer.restart();
                }
                return;
            }

            const previousBus = controller.currentBus;
            controller.detectAttempt = 0;
            retryTimer.stop();
            controller.monitors = _monitors;

            // Keep the selection on the same physical monitor when possible.
            let nextIndex = -1;
            for (let i = 0; i < controller.monitors.length; i++) {
                if (controller.monitors[i].bus === previousBus) {
                    nextIndex = i;
                    break;
                }
            }
            if (nextIndex < 0)
                nextIndex = controller.monitors.length > 0 ? 0 : -1;

            if (nextIndex !== controller.selectedMonitor)
                controller.selectedMonitor = nextIndex;
            else if (nextIndex >= 0)
                Qt.callLater(controller.pollMonitor);
        }
    }

    // One read per monitor for brightness and volume, plus the selected
    // monitor's input source.
    Process {
        id: vcpReader
        property string selectedBus: ""

        stdout: SplitParser {
            onRead: function (line) {
                const tab = line.indexOf("\t");
                if (tab < 0)
                    return;
                const bus = line.substring(0, tab);
                controller.applyVcpLine(line.substring(tab + 1), bus === controller.currentBus);
            }
        }

        stderr: StdioCollector {
            waitForEnd: true
        }

        function start() {
            if (controller.monitors.length === 0 || running)
                return;
            controller.beginVcpRead();
            selectedBus = controller.currentBus;
            command = controller.vcpReadCommand();
            running = true;
        }

        onExited: function (exitCode) {
            // A read for the previous monitor may still have been running when
            // the selection changed; fetch the new input source now.
            if (controller.open && controller.monitors.length > 0 && selectedBus !== controller.currentBus)
                Qt.callLater(controller.pollMonitor);
        }
    }

    Process {
        id: brightnessSetter
        property int pending: -1
        property int applied: -1
        property int writing: -1
        property var buses: []
        property int busIndex: 0
        property string bus: ""

        function request(value) {
            pending = value;
            flush();
        }

        function flush() {
            if (running || pending < 0 || pending === applied || controller.monitors.length === 0)
                return;

            applied = pending;
            writing = pending;
            buses = [];
            for (let i = 0; i < controller.monitors.length; i++)
                buses.push(controller.monitors[i].bus);
            busIndex = 0;
            startNext();
        }

        function startNext() {
            if (running || busIndex >= buses.length)
                return;
            bus = buses[busIndex];
            busIndex += 1;
            command = ["ddcutil", "--bus=" + bus, "setvcp", "10", String(writing)];
            running = true;
        }

        onExited: function (exitCode) {
            if (busIndex < buses.length)
                Qt.callLater(startNext);
            else if (pending >= 0 && pending !== applied)
                Qt.callLater(flush);
        }
    }

    Process {
        id: volumeSetter
        property int pending: -1
        property int applied: -1
        property int writing: -1
        property var buses: []
        property int busIndex: 0
        property string bus: ""

        function request(value) {
            pending = value;
            flush();
        }

        function flush() {
            if (running || pending < 0 || pending === applied || controller.monitors.length === 0)
                return;

            applied = pending;
            writing = pending;
            buses = [];
            for (let i = 0; i < controller.monitors.length; i++)
                buses.push(controller.monitors[i].bus);
            busIndex = 0;
            startNext();
        }

        function startNext() {
            if (running || busIndex >= buses.length)
                return;
            bus = buses[busIndex];
            busIndex += 1;
            command = ["ddcutil", "--bus=" + bus, "setvcp", "0x62", String(writing)];
            running = true;
        }

        onExited: function (exitCode) {
            if (busIndex < buses.length)
                Qt.callLater(startNext);
            else if (pending >= 0 && pending !== applied)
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
            if (running || pending === "" || pending === applied || controller.currentBus === "")
                return;
            bus = controller.currentBus;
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
            if (exitCode !== 0 || controller.adjusting)
                return;
            const value = parseInt(tempOutput.text.trim(), 10);
            if (!isNaN(value))
                controller.temperature = Math.max(2500, Math.min(6500, value));
        }
    }

    // Small ambience cues when the brightness slider reaches either extreme.
    Process {
        id: cricketSound
        command: ["paplay", Quickshell.shellPath("modules/bar/sources/sounds/crickets.wav")]
    }

    Process {
        id: birdSound
        command: ["paplay", Quickshell.shellPath("modules/bar/sources/sounds/birds.wav")]
    }

    // Debounce slider commits so a drag doesn't spawn a process per pixel.
    Timer {
        id: brightnessDebounce
        interval: 150
        onTriggered: brightnessSetter.request(controller.brightness)
    }

    Timer {
        id: volumeDebounce
        interval: 150
        onTriggered: volumeSetter.request(controller.volume)
    }

    Timer {
        id: temperatureDebounce
        interval: 150
        onTriggered: tempSetter.request(controller.temperature)
    }
}

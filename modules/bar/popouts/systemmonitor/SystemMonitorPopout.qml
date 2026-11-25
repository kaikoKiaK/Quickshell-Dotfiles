pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import "../animations"

PanelWindow {
    id: root
    required property ShellScreen targetScreen
    required property int barHeight
    required property var cpuMemoryWidget

    // ── Look & feel ──────────────────────────────────────────────────
    readonly property int cardWidth: 390
    readonly property int cardHeight: Math.min(780, root.targetScreen.height - root.barHeight - 14)
    readonly property color surface: "#101010"
    readonly property color cardSurface: "#161616"
    readonly property color cardBorder: "#232323"
    readonly property color textMain: "#eeeeee"
    readonly property color textDim: "#777777"
    readonly property color textFaint: "#555555"
    readonly property color accentGreen: "#55ff99"
    readonly property color accentBlue: "#84bfed"
    readonly property color accentOrange: "#ffaa55"
    readonly property color accentRed: "#ff5555"

    // ── Layout constants shared by the grouped process rows ──────────
    readonly property int rowPad: 10
    readonly property int rowGap: 6
    readonly property int chevronWidth: 12
    readonly property int iconWidth: 24
    readonly property int iconHeight: 24
    readonly property int cpuColumnWidth: 62
    readonly property int memColumnWidth: 72
    readonly property int killColumnWidth: 18

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: root.barHeight + root.cardHeight
    color: "transparent"
    exclusiveZone: 0

    // Keep the surface mapped while closed (same trick as MonitorsPopout)
    // so the first open does not pay for shader/text warm-up.
    readonly property bool open: root.cpuMemoryWidget.showSystemMonitor
    property real progress: root.open ? 1 : 0
    Behavior on progress {
        Anim {
            type: Anim.FastSpatial
        }
    }
    readonly property bool maskActive: root.open || root.progress > 0

    visible: true
    mask: Region {
        x: root.maskActive ? card.x : 0
        y: root.maskActive ? card.y : 0
        width: root.maskActive ? card.width : 0
        height: root.maskActive ? card.height : 0
    }

    property bool popoutHovered: false
    property bool dialogOpen: root.pendingKillPid >= 0

    function syncPopupHover() {
        root.cpuMemoryWidget.popupHovered = root.popoutHovered || root.dialogOpen;
    }

    onDialogOpenChanged: root.syncPopupHover()

    // ── Metrics ──────────────────────────────────────────────────────
    property real cpuPercent: 0
    property real cpuTempC: -1

    property real memTotalKb: 0
    property real memAvailableKb: 0

    property real diskUsedBytes: 0
    property real diskTotalBytes: 0

    property int processCount: 0
    property int threadCount: 0
    property int cpuCount: 1

    readonly property real memTotal: root.memTotalKb / 1024 / 1024
    readonly property real memUsed: Math.max(0, root.memTotal - root.memAvailableKb / 1024 / 1024)
    readonly property real memPercent: root.memTotal > 0 ? (root.memUsed / root.memTotal) * 100 : 0

    readonly property real diskTotal: root.diskTotalBytes / 1024 / 1024 / 1024
    readonly property real diskUsed: root.diskUsedBytes / 1024 / 1024 / 1024
    readonly property real diskPercent: root.diskTotal > 0 ? (root.diskUsed / root.diskTotal) * 100 : 0

    // ── Process model ────────────────────────────────────────────────
    property var allGroups: []
    property var processGroups: []
    property var expandedGroups: ({})
    property var pinnedGroups: ({})
    property var pinnedOrder: []
    property string filterText: ""

    property bool _cpuBaseline: false
    property real _prevCpuTotal: 0
    property real _prevCpuIdle: 0

    // ── Kill confirmation ────────────────────────────────────────────
    property int pendingKillPid: -1
    property string pendingKillName: ""

    // ── Helpers ──────────────────────────────────────────────────────
    function clampPercent(value) {
        return Math.max(0, Math.min(100, value));
    }

    function cpuColor(value) {
        if (value >= 80)
            return root.accentRed;
        if (value >= 50)
            return root.accentOrange;
        return root.accentGreen;
    }

    function formatTemp(value) {
        return value > 0 ? Math.round(value) + "°C" : "--";
    }

    function formatMemory(mb) {
        if (mb >= 1024)
            return (mb / 1024).toFixed(2) + " GB";
        return Math.round(mb) + " MB";
    }

    function prettyName(name) {
        if (!name || name.length === 0)
            return "Unknown";
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function groupIcon(name) {
        const n = String(name).toLowerCase();
        if (n.indexOf("brave") >= 0 || n.indexOf("chrom") >= 0)
            return "󰊯";
        if (n.indexOf("firefox") >= 0)
            return "󰈹";
        if (n.indexOf("cursor") >= 0 || n.indexOf("code") >= 0)
            return "󰨞";
        if (n.indexOf("spotify") >= 0)
            return "󰓇";
        if (n.indexOf("discord") >= 0)
            return "󰙯";
        if (n.indexOf("figma") >= 0)
            return "󰽉";
        if (n.indexOf("docker") >= 0)
            return "󰡨";
        if (n.indexOf("kitty") >= 0 || n.indexOf("alacritty") >= 0 || n.indexOf("konsole") >= 0)
            return "󰆍";
        if (n.indexOf("nvim") >= 0)
            return "";
        if (n.indexOf("quickshell") >= 0)
            return "󰒓";
        return "󰒓";
    }

    function groupColor(name) {
        const palette = [root.accentGreen, root.accentBlue, "#cba6f7", root.accentOrange, "#f38ba8", "#a6da95"];
        let hash = 0;
        const text = String(name);
        for (let i = 0; i < text.length; i++)
            hash = (hash * 31 + text.charCodeAt(i)) & 0x7fffffff;
        return palette[hash % palette.length];
    }

    function filteredGroups() {
        const query = root.filterText.trim().toLowerCase();
        const base = query.length > 0 ? root.allGroups : root.processGroups;
        if (query.length === 0)
            return base;
        return base.filter(group => group.displayName.toLowerCase().indexOf(query) >= 0);
    }

    readonly property int displayedGroupCount: root.filteredGroups().length

    function toggleGroup(name) {
        const next = Object.assign({}, root.expandedGroups);
        next[name] = !next[name];
        root.expandedGroups = next;
    }

    function groupSorter(a, b) {
        const aPinned = root.pinnedGroups[a.name] === true;
        const bPinned = root.pinnedGroups[b.name] === true;
        if (aPinned !== bPinned)
            return aPinned ? -1 : 1;
        if (aPinned) {
            const aIndex = root.pinnedOrder.indexOf(a.name);
            const bIndex = root.pinnedOrder.indexOf(b.name);
            if (aIndex !== bIndex)
                return aIndex - bIndex;
        }
        return b.cpu - a.cpu || b.mem - a.mem;
    }

    function applyGroupOrder() {
        const sorted = root.allGroups.slice().sort(root.groupSorter);
        root.allGroups = sorted;

        // Keep the default view focused on programs that actually use
        // something (about 20 MB RSS or any measurable CPU), but never hide
        // a pinned row. The program filter still searches the full list.
        let visible = sorted.filter(group => group.cpu >= 0.1 || group.mem >= 20 || root.pinnedGroups[group.name] === true);
        if (visible.length === 0)
            visible = sorted.slice(0, 12);
        root.processGroups = visible;
    }

    function togglePin(name) {
        const nextPinned = Object.assign({}, root.pinnedGroups);
        let nextOrder = root.pinnedOrder.slice();

        if (nextPinned[name] === true) {
            delete nextPinned[name];
            nextOrder = nextOrder.filter(item => item !== name);
        } else {
            nextPinned[name] = true;
            nextOrder.push(name);
        }

        root.pinnedGroups = nextPinned;
        root.pinnedOrder = nextOrder;
        root.applyGroupOrder();
    }

    function askKill(process) {
        root.pendingKillPid = process.pid;
        root.pendingKillName = root.prettyName(process.name);
    }

    function cancelKill() {
        root.pendingKillPid = -1;
        root.pendingKillName = "";
    }

    function confirmKill() {
        if (root.pendingKillPid < 0)
            return;
        killProcess.targetPid = root.pendingKillPid;
        root.pendingKillPid = -1;
        root.pendingKillName = "";
        killProcess.running = false;
        Qt.callLater(() => killProcess.running = true);
    }

    function rebuildGroups(processes) {
        const grouped = {};

        for (let i = 0; i < processes.length; i++) {
            const process = processes[i];
            const key = String(process.name || "unknown").toLowerCase();
            let group = grouped[key];
            if (!group) {
                group = {
                    name: key,
                    displayName: root.prettyName(process.name || "unknown"),
                    icon: root.groupIcon(process.name),
                    color: root.groupColor(key),
                    cpu: 0,
                    mem: 0,
                    count: 0,
                    processes: []
                };
                grouped[key] = group;
            }
            group.processes.push(process);
            group.cpu += process.cpu;
            group.mem += process.memMb;
            group.count += 1;
        }

        const groups = Object.keys(grouped).map(key => grouped[key]);
        groups.sort(root.groupSorter);
        for (let i = 0; i < groups.length; i++)
            groups[i].processes.sort((a, b) => b.cpu - a.cpu || b.memMb - a.memMb);

        root.allGroups = groups;
        root.applyGroupOrder();
    }

    function ingestCpuLine(text) {
        const parts = text.trim().split(/\s+/);
        if (parts.length < 5 || parts[0] !== "cpu")
            return;

        let total = 0;
        for (let i = 1; i <= 8 && i < parts.length; i++)
            total += parseFloat(parts[i]) || 0;

        const idle = (parseFloat(parts[4]) || 0) + (parseFloat(parts[5]) || 0);

        if (root._cpuBaseline && total > root._prevCpuTotal) {
            const diffTotal = total - root._prevCpuTotal;
            const diffIdle = idle - root._prevCpuIdle;
            root.cpuPercent = root.clampPercent(((diffTotal - diffIdle) / diffTotal) * 100);
        }

        root._prevCpuTotal = total;
        root._prevCpuIdle = idle;
        root._cpuBaseline = true;
    }

    function resetCpuBaseline() {
        root._cpuBaseline = false;
    }

    function refresh() {
        if (statsReader.running)
            return;
        statsReader.running = true;
    }

    function forceRefresh() {
        statsReader.running = false;
        Qt.callLater(() => statsReader.running = true);
    }

    onOpenChanged: {
        if (root.open) {
            root.resetCpuBaseline();
            // Seed the card with the bar's already-measured CPU value so the
            // first collector sample doesn't briefly show 0%.
            if (root.cpuMemoryWidget.cpuPercent > 0)
                root.cpuPercent = root.cpuMemoryWidget.cpuPercent;
            root.refresh();
        } else {
            root.filterText = "";
            root.cancelKill();
        }
    }

    Component.onCompleted: {
        if (root.open)
            root.refresh();
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.open
        onTriggered: root.refresh()
    }

    Process {
        id: statsReader
        command: ["sh", Quickshell.shellPath("modules/bar/popouts/systemmonitor/collect-system-stats.sh")]

        property var _processes: []

        stdout: SplitParser {
            onRead: function (line) {
                if (line.length === 0)
                    return;
                const parts = line.split("\t");

                switch (parts[0]) {
                case "MEM":
                    root.memTotalKb = parseFloat(parts[1]) || 0;
                    break;
                case "MEMAVAIL":
                    root.memAvailableKb = parseFloat(parts[1]) || 0;
                    break;
                case "DISK":
                    root.diskUsedBytes = parseFloat(parts[1]) || 0;
                    root.diskTotalBytes = parseFloat(parts[2]) || 0;
                    break;
                case "TEMP":
                    root.cpuTempC = (parseFloat(parts[1]) || 0) / 1000;
                    break;
                case "THREADS":
                    root.threadCount = parseInt(parts[1], 10) || 0;
                    break;
                case "CORES":
                    root.cpuCount = Math.max(1, parseInt(parts[1], 10) || 1);
                    break;
                case "CPU":
                    root.ingestCpuLine(parts[1]);
                    break;
                case "PROC":
                    statsReader._processes.push({
                        pid: parseInt(parts[1], 10) || 0,
                        // top reports CPU against a single core; normalise it
                        // to a share of the whole machine so program totals
                        // stay on the same scale as the overall CPU card.
                        cpu: (parseFloat(parts[2]) || 0) / root.cpuCount,
                        memMb: (parseFloat(parts[3]) || 0) / 1024,
                        name: parts[4] || "unknown"
                    });
                    break;
                }
            }
        }

        onRunningChanged: {
            if (running) {
                _processes = [];
            }
        }

        onExited: function (exitCode) {
            root.processCount = statsReader._processes.length;
            root.rebuildGroups(statsReader._processes);
        }
    }

    Process {
        id: killProcess
        property int targetPid: -1
        command: ["kill", "-TERM", String(targetPid)]
        onExited: function (exitCode) {
            killRefreshTimer.restart();
        }
    }

    Timer {
        id: killRefreshTimer
        interval: 300
        onTriggered: root.forceRefresh()
    }

    // ── Inline building blocks ───────────────────────────────────────
    component UsageBar: Item {
        id: usageBar
        property real value: 0
        property color fillColor: root.accentGreen
        property bool segmented: false
        property int segments: 34
        property int gap: 2

        implicitHeight: 5

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "#242424"
        }

        Rectangle {
            visible: !usageBar.segmented
            width: parent.width * Math.max(0, Math.min(1, usageBar.value / 100))
            height: parent.height
            radius: height / 2
            color: usageBar.fillColor
            Behavior on width {
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 250
                }
            }
        }

        Row {
            visible: usageBar.segmented
            anchors.fill: parent
            spacing: usageBar.gap

            Repeater {
                model: usageBar.segments

                delegate: Rectangle {
                    required property int index
                    width: (usageBar.width - (usageBar.segments - 1) * usageBar.gap) / usageBar.segments
                    height: usageBar.height
                    radius: 1
                    color: ((index + 0.5) / usageBar.segments) * 100 <= usageBar.value ? usageBar.fillColor : "#242424"
                }
            }
        }
    }

    component StatCard: Rectangle {
        id: stat
        property string title: ""
        property string value: ""
        property string titleMeta: ""
        property real percent: 0
        property color accent: root.accentGreen
        property bool segmented: false

        implicitHeight: 92
        radius: 8
        color: root.cardSurface
        border.color: root.cardBorder
        border.width: 1

        Text {
            id: statTitle
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: 10
            anchors.topMargin: 9
            text: stat.title.toUpperCase()
            color: root.textDim
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.weight: Font.Bold
            font.letterSpacing: 0.8
        }

        Text {
            id: statTitleMeta
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.baseline: statTitle.baseline
            text: stat.titleMeta
            color: stat.accent
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.weight: Font.Bold
        }

        Text {
            id: statValue
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: statBar.top
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.bottomMargin: 6
            text: stat.value
            color: root.textMain
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 20
            font.weight: Font.Bold
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 11
            horizontalAlignment: Text.AlignLeft
        }

        UsageBar {
            id: statBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.bottomMargin: 10
            height: 5
            value: stat.percent
            fillColor: stat.accent
            segmented: stat.segmented
        }
    }

    // ── Popout card ──────────────────────────────────────────────────
    Rectangle {
        id: card
        width: root.cardWidth
        height: root.cardHeight
        y: 0
        x: Math.round(Math.max(10, Math.min(root.targetScreen.width - root.cardWidth - 10, root.cpuMemoryWidget.x + root.cpuMemoryWidget.width / 2 - root.cardWidth / 2)))
        radius: 8
        color: root.surface
        border.color: "#2a2a2a"
        border.width: 1
        clip: true
        transformOrigin: Item.Top

        opacity: root.progress > 0 ? Math.min(1, root.progress * 3) : 0
        scale: 0.94 + 0.06 * root.progress

        HoverHandler {
            onHoveredChanged: {
                root.popoutHovered = hovered;
                root.syncPopupHover();
            }
        }

        Item {
            id: content
            anchors.fill: parent
            anchors.margins: 12

            Row {
                id: statsRow
                width: parent.width
                height: 86
                spacing: 8

                StatCard {
                    width: (statsRow.width - 16) / 3
                    height: statsRow.height
                    title: "CPU"
                    titleMeta: root.formatTemp(root.cpuTempC)
                    value: root.cpuPercent.toFixed(1) + "%"
                    percent: root.cpuPercent
                    accent: root.cpuColor(root.cpuPercent)
                    segmented: true
                }

                StatCard {
                    width: (statsRow.width - 16) / 3
                    height: statsRow.height
                    title: "Memory"
                    titleMeta: root.memPercent.toFixed(0) + "%"
                    value: root.memUsed.toFixed(1) + "/" + root.memTotal.toFixed(0) + "G"
                    percent: root.memPercent
                    accent: root.accentBlue
                }

                StatCard {
                    width: (statsRow.width - 16) / 3
                    height: statsRow.height
                    title: "Disk"
                    titleMeta: root.diskPercent.toFixed(0) + "%"
                    value: root.diskUsed.toFixed(0) + "/" + root.diskTotal.toFixed(0) + "G"
                    percent: root.diskPercent
                    accent: "#b9c0d4"
                }
            }

            Rectangle {
                id: processCard
                anchors.top: statsRow.bottom
                anchors.topMargin: 10
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                radius: 8
                color: root.cardSurface
                border.color: root.cardBorder
                border.width: 1
                clip: true

                Item {
                    id: processHeader
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    height: 38

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "PROCESSES"
                            color: root.textDim
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            font.letterSpacing: 0.8
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: countLabel.implicitWidth + 10
                            height: 20
                            radius: 12
                            color: "#242424"

                            Text {
                                id: countLabel
                                anchors.centerIn: parent
                                text: root.displayedGroupCount
                                color: "#aaaaaa"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Rectangle {
                        id: filterBox
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 158
                        height: 26
                        radius: 6
                        color: "#111111"
                        border.width: 1
                        border.color: filterInput.activeFocus ? "#3a3a3a" : root.cardBorder

                        Text {
                            id: searchIcon
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰍉"
                            color: root.textFaint
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                        }

                        TextInput {
                            id: filterInput
                            anchors.left: searchIcon.right
                            anchors.leftMargin: 5
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            height: parent.height
                            text: root.filterText
                            color: root.textMain
                            selectionColor: "#3a5a40"
                            selectedTextColor: root.textMain
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            selectByMouse: true
                            clip: true
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: root.filterText = text
                            Keys.onEscapePressed: {
                                text = "";
                                root.filterText = "";
                            }
                        }

                        Text {
                            visible: filterInput.text.length === 0
                            anchors.left: searchIcon.right
                            anchors.leftMargin: 5
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Filter program..."
                            color: root.textFaint
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }
                }

                Rectangle {
                    id: processHeaderSeparator
                    anchors.top: processHeader.bottom
                    anchors.topMargin: 4
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: root.cardBorder
                }

                Rectangle {
                    anchors.top: processHeaderSeparator.bottom
                    anchors.bottom: tableHeaderSeparator.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: "#1c1c1c"
                }

                Item {
                    id: tableHeader
                    anchors.top: processHeaderSeparator.bottom
                    anchors.topMargin: 4
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    height: 16

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: root.rowPad
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Program"
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: root.rowPad + root.killColumnWidth + root.rowGap
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.memColumnWidth
                        horizontalAlignment: Text.AlignHCenter
                        text: "Memory"
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: root.rowPad + root.killColumnWidth + root.rowGap + root.memColumnWidth + root.rowGap
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.cpuColumnWidth
                        horizontalAlignment: Text.AlignHCenter
                        text: "CPU %"
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    id: tableHeaderSeparator
                    anchors.top: tableHeader.bottom
                    anchors.topMargin: 4
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: root.cardBorder
                }

                Item {
                    id: listArea
                    anchors.top: tableHeaderSeparator.bottom
                    anchors.topMargin: 4
                    anchors.bottom: footer.top
                    anchors.bottomMargin: 6
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 0
                    anchors.rightMargin: 0
                    clip: true

                    Flickable {
                        id: processList
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: processColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: processColumn
                            width: processList.width
                            spacing: 2

                            Repeater {
                                model: root.filteredGroups()

                                delegate: Column {
                                    id: groupDelegate
                                    required property int index
                                    required property var modelData

                                    width: processColumn.width
                                    spacing: 2

                                    readonly property bool expanded: root.expandedGroups[groupDelegate.modelData.name] === true
                                    readonly property bool pinned: root.pinnedGroups[groupDelegate.modelData.name] === true

                                    Rectangle {
                                        id: groupRow
                                        x: root.rowPad
                                        width: parent.width - root.rowPad * 2
                                        height: 48
                                        radius: 6
                                        color: groupHover.hovered ? "#1c1c1c" : "transparent"

                                        HoverHandler {
                                            id: groupHover
                                        }

                                        TapHandler {
                                            enabled: !pinHover.hovered
                                            cursorShape: Qt.PointingHandCursor
                                            onTapped: root.toggleGroup(groupDelegate.modelData.name)
                                        }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: root.rowPad
                                            anchors.rightMargin: root.rowPad
                                            spacing: root.rowGap

                                            Text {
                                                width: root.chevronWidth
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "󰅂"
                                                color: groupHover.hovered ? "#aaaaaa" : root.textFaint
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 13
                                                rotation: groupDelegate.expanded ? 90 : 0
                                                Behavior on rotation {
                                                    NumberAnimation {
                                                        duration: 150
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                width: root.iconWidth
                                                height: root.iconHeight
                                                radius: 6
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: "#202020"

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: groupDelegate.modelData.icon
                                                    color: groupDelegate.modelData.color
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 18
                                                }
                                            }

                                            Column {
                                                width: groupRow.width - root.rowPad * 2 - root.chevronWidth - root.iconWidth - root.cpuColumnWidth - root.memColumnWidth - root.killColumnWidth - root.rowGap * 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 1

                                                Text {
                                                    width: parent.width
                                                    text: groupDelegate.modelData.displayName
                                                    color: root.textMain
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 14
                                                    font.weight: Font.Bold
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: groupDelegate.modelData.count + (groupDelegate.modelData.count === 1 ? " process" : " processes")
                                                    color: root.textFaint
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 11
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 1
                                                }
                                            }

                                            Item {
                                                width: root.cpuColumnWidth
                                                height: 32
                                                anchors.verticalCenter: parent.verticalCenter

                                                Column {
                                                    width: parent.width
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 3

                                                    Text {
                                                        width: parent.width
                                                        horizontalAlignment: Text.AlignHCenter
                                                        text: groupDelegate.modelData.cpu.toFixed(1) + "%"
                                                        color: root.cpuColor(groupDelegate.modelData.cpu)
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 13
                                                        font.weight: Font.Bold
                                                    }

                                                    UsageBar {
                                                        width: 42
                                                        height: 4
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        value: Math.min(100, groupDelegate.modelData.cpu)
                                                        fillColor: root.cpuColor(groupDelegate.modelData.cpu)
                                                    }
                                                }
                                            }

                                            Item {
                                                width: root.memColumnWidth
                                                height: 32
                                                anchors.verticalCenter: parent.verticalCenter

                                                Column {
                                                    width: parent.width
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 3

                                                    Text {
                                                        width: parent.width
                                                        horizontalAlignment: Text.AlignHCenter
                                                        text: root.formatMemory(groupDelegate.modelData.mem)
                                                        color: root.textMain
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 13
                                                        font.weight: Font.Bold
                                                    }

                                                    UsageBar {
                                                        width: 42
                                                        height: 4
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        value: Math.min(100, (groupDelegate.modelData.mem / Math.max(1, root.memTotal * 1024)) * 100)
                                                        fillColor: root.accentBlue
                                                    }
                                                }
                                            }

                                            Item {
                                                width: root.killColumnWidth
                                                height: 34
                                                anchors.verticalCenter: parent.verticalCenter

                                                Rectangle {
                                                    width: 18
                                                    height: 18
                                                    radius: 4
                                                    anchors.centerIn: parent
                                                    color: pinHover.hovered ? "#2a2a2a" : "transparent"
                                                    visible: groupHover.hovered || groupDelegate.pinned

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "󰐃"
                                                        color: groupDelegate.pinned ? root.accentOrange : root.textFaint
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 12
                                                    }

                                                    HoverHandler {
                                                        id: pinHover
                                                        cursorShape: Qt.PointingHandCursor
                                                    }

                                                    TapHandler {
                                                        cursorShape: Qt.PointingHandCursor
                                                        onTapped: root.togglePin(groupDelegate.modelData.name)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Repeater {
                                        model: groupDelegate.expanded ? groupDelegate.modelData.processes : []

                                        delegate: Rectangle {
                                            id: processRow
                                            required property var modelData

                                            x: root.rowPad
                                            width: groupDelegate.width - root.rowPad * 2
                                            height: 42
                                            radius: 5
                                            color: processHover.hovered ? "#1b1b1b" : "#141414"

                                            HoverHandler {
                                                id: processHover
                                            }

                                            Row {
                                                anchors.fill: parent
                                                anchors.leftMargin: root.rowPad
                                                anchors.rightMargin: root.rowPad
                                                spacing: root.rowGap

                                                Item {
                                                    width: root.chevronWidth
                                                    height: 1
                                                }

                                                Item {
                                                    width: root.iconWidth
                                                    height: 1
                                                }

                                                Column {
                                                    width: groupRow.width - root.rowPad * 2 - root.chevronWidth - root.iconWidth - root.cpuColumnWidth - root.memColumnWidth - root.killColumnWidth - root.rowGap * 5
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 1

                                                    Text {
                                                        width: parent.width
                                                        text: root.prettyName(processRow.modelData.name)
                                                        color: "#dddddd"
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                        maximumLineCount: 1
                                                    }

                                                    Text {
                                                        text: "PID " + processRow.modelData.pid
                                                        color: root.textFaint
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 10
                                                    }
                                                }

                                                Item {
                                                    width: root.cpuColumnWidth
                                                    height: 34
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Column {
                                                        width: parent.width
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        spacing: 3

                                                        Text {
                                                            width: parent.width
                                                            horizontalAlignment: Text.AlignHCenter
                                                            text: processRow.modelData.cpu.toFixed(1) + "%"
                                                            color: root.cpuColor(processRow.modelData.cpu)
                                                            font.family: "JetBrainsMono Nerd Font"
                                                            font.pixelSize: 11
                                                            font.weight: Font.Bold
                                                        }

                                                        UsageBar {
                                                            width: 42
                                                            height: 3
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            value: Math.min(100, processRow.modelData.cpu)
                                                            fillColor: root.cpuColor(processRow.modelData.cpu)
                                                        }
                                                    }
                                                }

                                                Item {
                                                    width: root.memColumnWidth
                                                    height: 34
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Text {
                                                        width: parent.width
                                                        horizontalAlignment: Text.AlignHCenter
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: root.formatMemory(processRow.modelData.memMb)
                                                        color: "#cccccc"
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 11
                                                    }
                                                }

                                                Item {
                                                    width: root.killColumnWidth
                                                    height: 34
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Rectangle {
                                                        width: 18
                                                        height: 18
                                                        radius: 4
                                                        anchors.centerIn: parent
                                                        color: killHover.hovered ? "#3a2020" : "transparent"

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "×"
                                                            color: killHover.hovered ? "#ff7777" : root.textFaint
                                                            font.family: "JetBrainsMono Nerd Font"
                                                            font.pixelSize: 14
                                                            font.weight: Font.Bold
                                                        }

                                                        HoverHandler {
                                                            id: killHover
                                                            cursorShape: Qt.PointingHandCursor
                                                        }

                                                        TapHandler {
                                                            cursorShape: Qt.PointingHandCursor
                                                            onTapped: root.askKill(processRow.modelData)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        x: 0
                                        width: parent.width
                                        height: 1
                                        color: root.cardBorder
                                        visible: groupDelegate.index < root.displayedGroupCount - 1
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.displayedGroupCount === 0
                        text: root.allGroups.length === 0 ? "Collecting processes..." : "No matching programs"
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }

                Item {
                    id: footer
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    anchors.bottomMargin: 8
                    height: 18

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.processCount + " processes · " + root.threadCount + " threads"
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }
            }
        }

        // ── Kill confirmation ────────────────────────────────────────
        Rectangle {
            id: confirmScrim
            anchors.fill: parent
            z: 100
            visible: root.pendingKillPid >= 0
            color: "#b3000000"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: {}
            }

            Rectangle {
                width: 286
                height: 148
                anchors.centerIn: parent
                radius: 10
                color: "#181818"
                border.color: "#2e2e2e"
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8

                    Text {
                        width: parent.width
                        text: "Kill process?"
                        color: root.textMain
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    Text {
                        width: parent.width
                        text: root.pendingKillName + "  ·  PID " + root.pendingKillPid
                        color: "#bbbbbb"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: "This will send SIGTERM to the process. Unsaved work may be lost."
                        color: root.textFaint
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        wrapMode: Text.Wrap
                    }

                    Item {
                        width: parent.width
                        height: 8
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: 8

                        Rectangle {
                            width: 78
                            height: 30
                            radius: 6
                            color: cancelHover.hovered ? "#262626" : "#1e1e1e"
                            border.color: "#303030"
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: "#cccccc"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }

                            HoverHandler {
                                id: cancelHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: root.cancelKill()
                            }
                        }

                        Rectangle {
                            width: 78
                            height: 30
                            radius: 6
                            color: killConfirmHover.hovered ? "#4a2020" : "#351c1c"
                            border.color: "#6b2c2c"
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Kill"
                                color: "#ff8888"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }

                            HoverHandler {
                                id: killConfirmHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                cursorShape: Qt.PointingHandCursor
                                onTapped: root.confirmKill()
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import "../../../theme"

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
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
    readonly property color surface: Theme.background
    readonly property color cardSurface: Theme.surface
    readonly property color cardBorder: Theme.borderSubtle
    readonly property color textMain: Theme.text
    readonly property color textDim: Theme.textDisabled
    readonly property color textFaint: Theme.textFaint
    readonly property color textColumnHeader: Theme.columnHeader
    readonly property color accentGreen: Theme.success
    readonly property color accentBlue: Theme.blueSoft
    readonly property color accentOrange: Theme.warning
    readonly property color accentRed: Theme.error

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

    // The filter field needs keyboard access; on-demand lets a click focus it
    // without stealing focus just from hovering the popout open.
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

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

    onDialogOpenChanged: SystemMonitorLogic.syncPopupHover(root)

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
    // Pure formatting/grouping helpers and process logic live in
    // SystemMonitorLogic.qml; the state they operate on stays here.

    readonly property int displayedGroupCount: SystemMonitorLogic.filteredGroups(root).length

    onOpenChanged: {
        if (root.open) {
            SystemMonitorLogic.resetCpuBaseline(root);
            // Seed the card with the bar's already-measured CPU value so the
            // first collector sample doesn't briefly show 0%.
            if (root.cpuMemoryWidget.cpuPercent > 0)
                root.cpuPercent = root.cpuMemoryWidget.cpuPercent;
            SystemMonitorLogic.refresh(statsReader);
        } else {
            root.filterText = "";
            SystemMonitorLogic.cancelKill(root);
        }
    }

    Component.onCompleted: {
        if (root.open)
            SystemMonitorLogic.refresh(statsReader);
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.open
        onTriggered: SystemMonitorLogic.refresh(statsReader)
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
                    SystemMonitorLogic.ingestCpuLine(root, parts[1]);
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
            SystemMonitorLogic.rebuildGroups(root, statsReader._processes);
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
        onTriggered: SystemMonitorLogic.forceRefresh(statsReader)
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
            color: Theme.surfaceActive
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
                    color: ((index + 0.5) / usageBar.segments) * 100 <= usageBar.value ? usageBar.fillColor : Theme.surfaceActive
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
        border.color: Theme.border
        border.width: 1
        clip: true
        transformOrigin: Item.Top

        opacity: root.progress > 0 ? Math.min(1, root.progress * 3) : 0
        scale: 0.94 + 0.06 * root.progress

        HoverHandler {
            onHoveredChanged: {
                root.popoutHovered = hovered;
                SystemMonitorLogic.syncPopupHover(root);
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
                    titleMeta: SystemMonitorLogic.formatTemp(root.cpuTempC)
                    value: root.cpuPercent.toFixed(1) + "%"
                    percent: root.cpuPercent
                    accent: SystemMonitorLogic.cpuColor(root, root.cpuPercent)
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
                    accent: Theme.chartText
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
                            color: root.textColumnHeader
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
                            color: Theme.surfaceActive

                            Text {
                                id: countLabel
                                anchors.centerIn: parent
                                text: root.displayedGroupCount
                                color: Theme.textSecondary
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
                        color: Theme.inputAlt
                        border.width: 1
                        border.color: filterInput.activeFocus ? Theme.borderStrong : root.cardBorder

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
                            selectionColor: Theme.selectionGreen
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
                    color: Theme.surfaceRaised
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
                        color: root.textColumnHeader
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
                        color: root.textColumnHeader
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
                        color: root.textColumnHeader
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
                                model: SystemMonitorLogic.filteredGroups(root)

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
                                        color: groupHover.hovered ? Theme.surfaceRaised : "transparent"

                                        HoverHandler {
                                            id: groupHover
                                        }

                                        TapHandler {
                                            enabled: !pinHover.hovered
                                            cursorShape: Qt.PointingHandCursor
                                            onTapped: SystemMonitorLogic.toggleGroup(root, groupDelegate.modelData.name)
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
                                                color: groupHover.hovered ? Theme.textSecondary : root.textFaint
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
                                                color: Theme.surfaceSubtle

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
                                                        color: SystemMonitorLogic.cpuColor(root, groupDelegate.modelData.cpu)
                                                        font.family: "JetBrainsMono Nerd Font"
                                                        font.pixelSize: 13
                                                        font.weight: Font.Bold
                                                    }

                                                    UsageBar {
                                                        width: 42
                                                        height: 4
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        value: Math.min(100, groupDelegate.modelData.cpu)
                                                        fillColor: SystemMonitorLogic.cpuColor(root, groupDelegate.modelData.cpu)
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
                                                        text: SystemMonitorLogic.formatMemory(groupDelegate.modelData.mem)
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
                                                    color: pinHover.hovered ? Theme.border : "transparent"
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
                                                        onTapped: SystemMonitorLogic.togglePin(root, groupDelegate.modelData.name)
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
                                            color: processHover.hovered ? Theme.surfaceProcessHover : Theme.surfaceProcess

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
                                                        text: SystemMonitorLogic.prettyName(processRow.modelData.name)
                                                        color: Theme.textSoft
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
                                                            color: SystemMonitorLogic.cpuColor(root, processRow.modelData.cpu)
                                                            font.family: "JetBrainsMono Nerd Font"
                                                            font.pixelSize: 11
                                                            font.weight: Font.Bold
                                                        }

                                                        UsageBar {
                                                            width: 42
                                                            height: 3
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            value: Math.min(100, processRow.modelData.cpu)
                                                            fillColor: SystemMonitorLogic.cpuColor(root, processRow.modelData.cpu)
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
                                                        text: SystemMonitorLogic.formatMemory(processRow.modelData.memMb)
                                                        color: Theme.textBody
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
                                                        color: killHover.hovered ? Theme.dangerSurfaceAlt : "transparent"

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "×"
                                                            color: killHover.hovered ? Theme.errorHover : root.textFaint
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
                                                            onTapped: SystemMonitorLogic.askKill(root, processRow.modelData)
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
            color: Theme.scrim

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
                color: Theme.surfaceGhost
                border.color: Theme.borderMenu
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
                        color: Theme.textMutedAlt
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
                            color: cancelHover.hovered ? Theme.surfaceCancel : Theme.surfaceHover
                            border.color: Theme.borderInput
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Theme.textBody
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
                                onTapped: SystemMonitorLogic.cancelKill(root)
                            }
                        }

                        Rectangle {
                            width: 78
                            height: 30
                            radius: 6
                            color: killConfirmHover.hovered ? Theme.dangerSurfaceHover : Theme.dangerSurface
                            border.color: Theme.dangerBorder
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Kill"
                                color: Theme.errorSoft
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
                                onTapped: SystemMonitorLogic.confirmKill(root, killProcess)
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import "../theme"

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "components"
import "logic.js" as Logic

PanelWindow {
    id: root

    // ── Public API ──────────────────────────────────────────────────────────
    required property ShellScreen targetScreen
    property bool launcherVisible: false
    property bool showKeybinds: false
    signal closeRequested
    signal commandRequested(string commandId)

    // ── Window setup ────────────────────────────────────────────────────────
    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusiveZone: 0
    color: "transparent"
    visible: root.launcherVisible
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: launcherVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ── Filtered app list ─────────────────────────────────────────────────
    property int selectedIndex: 0

    // `:query` switches the launcher into emoji mode.
    property bool emojiMode: searchField.text.startsWith(":")
    property string emojiQuery: root.emojiMode ? searchField.text.slice(1).trim() : ""
    property var emojiData: []

    // `>query` switches the launcher into command palette mode.
    property bool commandMode: searchField.text.startsWith(">")
    property string commandQuery: root.commandMode ? searchField.text.slice(1).trim() : ""

    // Opened by the "Switch Color Scheme" command. Lists the available palettes
    // with a preview of the colours each one uses.
    property bool schemeMode: false
    property string schemeQuery: root.schemeMode ? searchField.text.trim() : ""

    property var filteredApps: Logic.filteredApps(DesktopEntries.applications.values, searchField.text.toLowerCase().trim())

    // ── File search results (populated asynchronously by fileSearchProcess) ─
    property var fileResults: []

    // ── Combined results shown in the list (apps first, then matching files)
    property var combinedResults: root.schemeMode ? Logic.schemeResults(Theme.schemeInfo, root.schemeQuery, Theme.scheme) : root.emojiMode ? Logic.emojiResults(root.emojiData, root.emojiQuery) : root.commandMode ? Logic.commandResults(root.commandQuery) : Logic.combinedResults(root.filteredApps, root.fileResults, searchField.text.trim())

    // Emoji dataset (vendored from the Unicode list shipped with noctalia, MIT).
    FileView {
        id: emojiFile
        path: Qt.resolvedUrl("emoji.json").toString().replace("file://", "")
        blockLoading: true
        watchChanges: false
        printErrors: true

        function parseEmojis() {
            try {
                root.emojiData = JSON.parse(text());
            } catch (e) {
                console.warn("Failed to parse emoji.json:", e);
            }
        }

        onLoaded: parseEmojis()
        Component.onCompleted: parseEmojis()
    }

    // ── File search process ─────────────────────────────────────────────────
    // Debounced so we don't spawn a search on every keystroke.
    Timer {
        id: fileSearchDebounce
        interval: 180
        repeat: false
        onTriggered: {
            root.fileResults = [];
            Logic.runFileSearch(searchField.text.trim(), fileSearchProcess);
        }
    }
    Process {
        id: fileSearchProcess
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                let entry = Logic.processFileSearchLine(line);
                if (entry)
                    root.fileResults = root.fileResults.concat([entry]);
            }
        }
    }

    // ── Focus & reset when shown ──────────────────────────────────────────
    onLauncherVisibleChanged: {
        if (launcherVisible) {
            searchField.text = "";
            root.selectedIndex = 0;
            root.fileResults = [];
            root.showKeybinds = false;
            root.schemeMode = false;
            searchField.forceActiveFocus();
        } else {
            fileSearchProcess.running = false;
            root.schemeMode = false;
        }
    }

    function launchSelected() {
        const entry = root.combinedResults[root.selectedIndex];
        if (entry && entry.kind === "scheme") {
            Theme.setScheme(entry.id);
            root.close();
            return;
        }
        if (entry && entry.kind === "command") {
            // Commands owned by the theme singleton are handled locally.
            if (entry.id === "toggle-theme") {
                Theme.toggleMode();
                root.close();
                return;
            }
            // The scheme picker lives inside the launcher, so handle it here.
            if (entry.id === "switch-color-scheme") {
                root.enterSchemeMode();
                return;
            }
            // Other command palette entries are dispatched to shell.qml, which
            // owns the windows and state the commands operate on.
            root.close();
            root.commandRequested(entry.id);
            return;
        }
        Logic.launchSelected(root.combinedResults, root.selectedIndex);
        root.close();
    }

    function enterSchemeMode() {
        root.showKeybinds = false;
        root.fileResults = [];
        fileSearchProcess.running = false;
        root.schemeMode = true;
        searchField.text = "";
        root.selectedIndex = 0;
        searchField.forceActiveFocus();
    }

    function exitSchemeMode() {
        root.schemeMode = false;
        searchField.text = "";
        root.selectedIndex = 0;
        searchField.forceActiveFocus();
    }

    function toggleKeybinds() {
        root.showKeybinds = !root.showKeybinds;
        root.schemeMode = false;
        searchField.text = "";
        root.selectedIndex = 0;
        root.fileResults = [];
        fileSearchProcess.running = false;
        if (root.showKeybinds)
            keybindsPanel.reload();
        searchField.forceActiveFocus();
    }

    function toggleEmoji() {
        root.showKeybinds = false;
        root.schemeMode = false;
        root.fileResults = [];
        fileSearchProcess.running = false;
        if (root.emojiMode) {
            searchField.text = "";
        } else {
            searchField.text = ":";
            searchField.cursorPosition = 1;
        }
        root.selectedIndex = 0;
        searchField.forceActiveFocus();
    }

    // Open directly in emoji mode (used by the `emoji` IPC target).
    function openEmoji(query) {
        root.showKeybinds = false;
        root.schemeMode = false;
        root.fileResults = [];
        fileSearchProcess.running = false;
        searchField.text = ":" + (query !== undefined && query !== null ? String(query) : "");
        searchField.cursorPosition = searchField.text.length;
        root.selectedIndex = 0;
        searchField.forceActiveFocus();
    }

    function close() {
        searchField.text = "";
        root.selectedIndex = 0;
        root.fileResults = [];
        root.showKeybinds = false;
        root.schemeMode = false;
        fileSearchProcess.running = false;
        root.closeRequested();
    }

    // ── Overlay backdrop ─────────────────────────────────────────────────
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.black
        opacity: root.launcherVisible ? 0.55 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        // Taps on child items can still reach this handler, so only dismiss
        // when the tap is actually outside the panel.
        TapHandler {
            onTapped: eventPoint => {
                const panelPos = backdrop.mapFromItem(panel, 0, 0);
                const x = eventPoint.position.x;
                const y = eventPoint.position.y;
                const inside = x >= panelPos.x && y >= panelPos.y && x <= panelPos.x + panel.width && y <= panelPos.y + panel.height;
                if (!inside)
                    root.close();
            }
        }
    }

    // ── Launcher panel ────────────────────────────────────────────────────
    Rectangle {
        id: panel
        width: 560
        height: column.implicitHeight + 24
        anchors.centerIn: parent

        radius: 12
        color: Theme.background
        border.color: Theme.border
        border.width: 1

        opacity: root.launcherVisible ? 1 : 0
        scale: root.launcherVisible ? 1 : 0.96
        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }

        // Subtle glow border
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.color: Theme.accent
            border.width: 1
            opacity: 0.25
        }

        // Consume clicks on the panel so they don't reach the backdrop.
        TapHandler {}

        Column {
            id: column
            anchors.fill: parent
            anchors.margins: 12
            spacing: 0

            // ── Search row ───────────────────────────────────────────────
            Row {
                id: searchRow
                width: parent.width
                spacing: 10

                Text {
                    id: searchIcon
                    anchors.verticalCenter: parent.verticalCenter
                    // Terminal glyph signals command palette mode, palette
                    // glyph signals the color scheme picker.
                    text: root.schemeMode ? "󰏘" : root.commandMode ? "\uf120" : "\uf002"
                    color: Theme.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                }

                TextInput {
                    id: searchField
                    width: parent.width - searchIcon.width - emojiButton.width - keybindsButton.width - searchRow.spacing * 3
                    height: 40
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: root.schemeMode ? "Search color schemes..." : root.showKeybinds ? "Search keybinds..." : root.commandMode ? "Search commands..." : root.emojiMode ? "Search emojis..." : "Search applications and files..."
                        color: Theme.textGhost
                        font: searchField.font
                        visible: searchField.text === ""
                    }

                    onTextChanged: {
                        root.selectedIndex = 0;
                        if (root.showKeybinds || root.schemeMode) {
                            fileSearchDebounce.stop();
                            fileSearchProcess.running = false;
                            root.fileResults = [];
                            return;
                        }
                        if (searchField.text.startsWith(":") || searchField.text.startsWith(">")) {
                            fileSearchDebounce.stop();
                            fileSearchProcess.running = false;
                            root.fileResults = [];
                            return;
                        }
                        var query = searchField.text.trim();
                        if (query.length < 2) {
                            fileSearchDebounce.stop();
                            fileSearchProcess.running = false;
                            root.fileResults = [];
                        } else {
                            fileSearchDebounce.restart();
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            if (root.showKeybinds)
                                root.toggleKeybinds();
                            else if (root.schemeMode)
                                root.exitSchemeMode();
                            else if (root.emojiMode || root.commandMode)
                                searchField.text = "";
                            else
                                root.close();
                            event.accepted = true;
                            return;
                        }

                        if (root.showKeybinds) {
                            if (event.key === Qt.Key_Down) {
                                keybindsPanel.scrollBy(48);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Up) {
                                keybindsPanel.scrollBy(-48);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                event.accepted = true;
                            }
                            return;
                        }

                        if (event.key === Qt.Key_Down) {
                            if (root.selectedIndex < root.combinedResults.length - 1)
                                root.selectedIndex++;
                            listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (root.selectedIndex > 0)
                                root.selectedIndex--;
                            listView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.launchSelected();
                            event.accepted = true;
                        }
                    }
                }

                Item {
                    id: emojiButton
                    width: 30
                    height: 40
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: root.emojiMode ? Theme.selection : (emojiArea.containsMouse ? Theme.surfaceAlt : "transparent")
                        border.color: root.emojiMode ? Theme.accent : "transparent"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "\uf118"
                            color: root.emojiMode ? Theme.accent : (emojiArea.containsMouse ? Theme.textSoft : Theme.textDisabled)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                        }
                    }

                    MouseArea {
                        id: emojiArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleEmoji()
                    }
                }

                Item {
                    id: keybindsButton
                    width: 30
                    height: 40
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: root.showKeybinds ? Theme.selection : (keybindsArea.containsMouse ? Theme.surfaceAlt : "transparent")
                        border.color: root.showKeybinds ? Theme.accent : "transparent"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "\uf11c"
                            color: root.showKeybinds ? Theme.accent : (keybindsArea.containsMouse ? Theme.textSoft : Theme.textDisabled)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                        }
                    }

                    MouseArea {
                        id: keybindsArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleKeybinds()
                    }
                }
            }

            // ── Divider ──────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            // ── Results list / keybinds panel ───────────────────────────
            Item {
                id: contentArea
                width: parent.width
                height: root.showKeybinds ? keybindsPanel.implicitHeight : resultsItem.height

                Item {
                    id: resultsItem
                    width: parent.width
                    height: listView.height
                    implicitHeight: height
                    visible: !root.showKeybinds

                    ListView {
                        id: listView
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: {
                            const rows = root.schemeMode ? 6 : 5;
                            const rowHeight = root.schemeMode ? 52 : 44;
                            return Math.min(rows * rowHeight + (rows - 1) * 2 + 8 + 4, contentHeight + topMargin + bottomMargin);
                        }
                        clip: true
                        model: root.combinedResults
                        spacing: 2
                        topMargin: 8
                        bottomMargin: 4
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            contentItem: Rectangle {
                                implicitWidth: 4
                                radius: 2
                                color: Theme.textFaint
                            }
                            background: Item {}
                        }

                        add: Transition {
                            NumberAnimation {
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 120
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                property: "y"
                                from: listView.y + 8
                                duration: 120
                                easing.type: Easing.OutCubic
                            }
                        }

                        remove: Transition {
                            NumberAnimation {
                                property: "opacity"
                                to: 0
                                duration: 80
                                easing.type: Easing.InCubic
                            }
                            NumberAnimation {
                                property: "y"
                                to: listView.y + 8
                                duration: 80
                                easing.type: Easing.InCubic
                            }
                        }

                        displaced: Transition {
                            NumberAnimation {
                                properties: "y"
                                duration: 140
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.combinedResults.length === 0
                            text: root.schemeMode ? "No color schemes found" : root.commandMode ? "No commands found" : root.emojiMode ? "No emojis found" : "No results"
                            color: Theme.textGhost
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                        }

                        delegate: Item {
                            id: delegateRoot
                            required property var modelData
                            required property int index
                            width: listView.width - 12
                            height: modelData.kind === "scheme" ? 52 : modelData.kind === "file" ? 46 : 44

                            Loader {
                                anchors.fill: parent
                                sourceComponent: {
                                    if (delegateRoot.modelData.kind === "app")
                                        return appComponent;
                                    if (delegateRoot.modelData.kind === "file")
                                        return fileComponent;
                                    if (delegateRoot.modelData.kind === "emoji")
                                        return emojiComponent;
                                    if (delegateRoot.modelData.kind === "command")
                                        return commandComponent;
                                    if (delegateRoot.modelData.kind === "scheme")
                                        return schemeComponent;
                                    return calcComponent;
                                }
                            }

                            Component {
                                id: appComponent
                                AppEntry {
                                    appName: delegateRoot.modelData.name
                                    appIcon: delegateRoot.modelData.icon
                                    appExec: ""
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12

                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }

                            Component {
                                id: fileComponent
                                FileEntry {
                                    fileName: delegateRoot.modelData.name
                                    fileDir: delegateRoot.modelData.dir
                                    fileIcon: delegateRoot.modelData.icon
                                    fallbackGlyph: delegateRoot.modelData.glyph
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12

                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }

                            Component {
                                id: calcComponent
                                CalcEntry {
                                    label: delegateRoot.modelData.name
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12
                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }

                            Component {
                                id: emojiComponent
                                EmojiEntry {
                                    emoji: delegateRoot.modelData.emoji
                                    emojiName: delegateRoot.modelData.name
                                    category: delegateRoot.modelData.category
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12

                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }

                            Component {
                                id: commandComponent
                                CommandEntry {
                                    commandName: delegateRoot.modelData.name
                                    commandDescription: delegateRoot.modelData.description
                                    commandCategory: delegateRoot.modelData.category
                                    commandGlyph: delegateRoot.modelData.glyph
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12

                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }

                            Component {
                                id: schemeComponent
                                SchemeEntry {
                                    schemeId: delegateRoot.modelData.id
                                    schemeName: delegateRoot.modelData.name
                                    schemeDescription: delegateRoot.modelData.description
                                    schemeColors: delegateRoot.modelData.colors
                                    isCurrent: delegateRoot.modelData.isCurrent
                                    isSelected: delegateRoot.index === root.selectedIndex
                                    itemIndex: delegateRoot.index
                                    width: listView.width - 12

                                    onActivated: root.launchSelected()
                                    onHoverChanged: idx => root.selectedIndex = idx
                                }
                            }
                        }
                    }
                }

                KeybindsPanel {
                    id: keybindsPanel
                    width: parent.width
                    height: parent.height
                    filterText: searchField.text
                    visible: root.showKeybinds
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Item {
    id: panel

    required property string filterText

    property var entries: []
    property bool loading: false
    property string error: ""

    readonly property var items: panel.buildItems(panel.entries, panel.filterText)
    readonly property int matchCount: {
        let count = 0;
        for (let i = 0; i < panel.items.length; i++) {
            if (panel.items[i].kind === "bind")
                count++;
        }
        return count;
    }

    implicitHeight: 380

    onFilterTextChanged: if (listView)
        listView.contentY = 0

    function reload() {
        panel.loading = true;
        panel.error = "";
        keybindsProcess.running = true;
    }

    function scrollBy(delta) {
        const maxY = Math.max(0, listView.contentHeight - listView.height);
        listView.contentY = Math.max(0, Math.min(maxY, listView.contentY + delta));
    }

    function buildItems(entries, filter) {
        const query = filter.trim().toLowerCase();
        const groups = [];
        const groupMap = {};

        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            const category = entry.category || "Keybinds";
            const haystack = (category + " " + entry.keys + " " + entry.description).toLowerCase();
            if (query.length > 0 && haystack.indexOf(query) < 0)
                continue;

            if (!groupMap[category]) {
                groupMap[category] = {
                    title: category,
                    items: []
                };
                groups.push(groupMap[category]);
            }
            groupMap[category].items.push(entry);
        }

        const items = [];
        for (let i = 0; i < groups.length; i++) {
            items.push({
                kind: "header",
                title: groups[i].title
            });
            for (let j = 0; j < groups[i].items.length; j++) {
                const entry = groups[i].items[j];
                items.push({
                    kind: "bind",
                    keys: entry.keys,
                    description: entry.description,
                    locked: entry.locked === true,
                    mouse: entry.mouse === true
                });
            }
        }
        return items;
    }

    function keyParts(keys) {
        return String(keys).split(" + ");
    }

    function formatKey(key) {
        const value = String(key).trim();
        const names = {
            RETURN: "Enter",
            SPACE: "Space",
            left: "Left",
            right: "Right",
            up: "Up",
            down: "Down",
            mouse_down: "Scroll Down",
            mouse_up: "Scroll Up"
        };
        if (names[value])
            return names[value];
        if (value.indexOf("mouse:") === 0) {
            const button = value.substring(6);
            if (button === "272")
                return "LMB";
            if (button === "273")
                return "RMB";
            if (button === "274")
                return "MMB";
            return "Mouse " + button;
        }
        return value;
    }

    Process {
        id: keybindsProcess
        command: ["lua", Quickshell.shellPath("modules/launcher/scripts/get-keybinds.lua")]

        stdout: StdioCollector {
            id: keybindsOutput
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: keybindsError
            waitForEnd: true
        }

        onExited: function (exitCode) {
            panel.loading = false;

            if (exitCode !== 0) {
                const message = keybindsError.text.trim().split("\n")[0];
                panel.error = message.length > 0 ? message : "Could not read keybinds.";
                panel.entries = [];
                return;
            }

            try {
                const parsed = JSON.parse(keybindsOutput.text);
                panel.entries = Array.isArray(parsed) ? parsed : [];
            } catch (e) {
                panel.error = "Could not parse keybinds.";
                panel.entries = [];
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Item {
            id: header
            width: parent.width
            height: 22

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Keybinds"
                color: "#eeeeee"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 14
                font.weight: Font.Bold
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: panel.matchCount + (panel.filterText.trim() === "" ? " bindings" : " matches")
                color: "#666666"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }
        }

        Item {
            width: parent.width
            height: parent.height - header.height - parent.spacing

            ListView {
                id: listView
                anchors.fill: parent
                anchors.rightMargin: 10
                clip: true
                model: panel.items
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: delegateRoot
                    required property var modelData
                    required property int index
                    width: listView.width
                    height: modelData.kind === "header" ? 28 : 36

                    Loader {
                        anchors.fill: parent
                        sourceComponent: delegateRoot.modelData.kind === "header" ? headerComponent : bindComponent
                    }

                    Component {
                        id: headerComponent
                        Item {
                            width: listView.width
                            height: 28

                            Text {
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 2
                                width: parent.width
                                text: delegateRoot.modelData.title
                                color: "#8caaee"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Component {
                        id: bindComponent
                        Rectangle {
                            id: bindRow
                            width: listView.width
                            height: 36
                            radius: 6
                            color: bindHover.hovered ? "#161616" : "transparent"

                            HoverHandler {
                                id: bindHover
                            }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 10

                                Row {
                                    id: keysRow
                                    width: 170
                                    clip: true
                                    spacing: 4
                                    anchors.verticalCenter: parent.verticalCenter

                                    Repeater {
                                        model: panel.keyParts(delegateRoot.modelData.keys)

                                        delegate: Rectangle {
                                            id: keyPart
                                            required property string modelData
                                            height: 22
                                            width: keyLabel.implicitWidth + 12
                                            radius: 4
                                            color: "#1e1f20"
                                            border.color: "#3a3a3a"
                                            border.width: 1

                                            Text {
                                                id: keyLabel
                                                anchors.centerIn: parent
                                                text: panel.formatKey(keyPart.modelData)
                                                color: "#dddddd"
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - keysRow.width - parent.spacing - (lockIcon.visible ? lockIcon.width + 8 : 0)
                                    text: delegateRoot.modelData.description
                                    color: "#bbbbbb"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }

                                Text {
                                    id: lockIcon
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: delegateRoot.modelData.locked === true
                                    text: "\uf023"
                                    color: "#666666"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }

            ScrollBar {
                id: scrollBar
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                policy: ScrollBar.AsNeeded
                size: listView.visibleArea.heightRatio
                position: listView.visibleArea.yPosition
                onPositionChanged: {
                    if (pressed)
                        listView.contentY = position * listView.contentHeight;
                }
                contentItem: Rectangle {
                    implicitWidth: 4
                    radius: 2
                    color: "#555555"
                }
                background: Item {}
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 24
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                visible: panel.loading || panel.error.length > 0 || panel.items.length === 0
                text: panel.loading ? "Loading keybinds\u2026" : (panel.error.length > 0 ? panel.error : "No keybinds match")
                color: panel.error.length > 0 ? "#f38ba8" : "#555555"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }
        }
    }
}

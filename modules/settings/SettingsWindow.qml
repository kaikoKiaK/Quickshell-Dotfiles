pragma ComponentBehavior: Bound
import "../theme"
import "../bar/popouts/animations"

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

// Centered system settings window. For now it presents the settings collected
// from the Hyprland Lua config in a read-only browser.
PanelWindow {
    id: root

    required property ShellScreen targetScreen

    property bool settingsVisible: false
    signal closeRequested

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    exclusiveZone: 0
    color: "transparent"
    visible: root.settingsVisible
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.settingsVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property int selectedSection: 0

    readonly property var activeSection: (root.selectedSection >= 0 && root.selectedSection < hyprSettings.sections.length) ? hyprSettings.sections[root.selectedSection] : null

    readonly property int settingCount: {
        const section = root.activeSection;
        if (!section || !section.groups)
            return 0;
        let count = 0;
        for (let i = 0; i < section.groups.length; ++i)
            count += section.groups[i].rows.length;
        return count;
    }

    readonly property var contentRows: {
        const section = root.activeSection;
        if (!section || !section.groups)
            return [];
        const rows = [];
        for (let i = 0; i < section.groups.length; ++i) {
            const group = section.groups[i];
            if (!group.rows || group.rows.length === 0)
                continue;
            rows.push({
                kind: "group",
                title: group.title
            });
            for (let j = 0; j < group.rows.length; ++j) {
                rows.push({
                    kind: "row",
                    label: group.rows[j].label,
                    value: group.rows[j].value
                });
            }
        }
        return rows;
    }

    function close() {
        root.closeRequested();
    }

    onSelectedSectionChanged: settingsList.positionViewAtBeginning()

    Connections {
        target: hyprSettings
        function onSectionsChanged() {
            if (root.selectedSection >= hyprSettings.sections.length)
                root.selectedSection = 0;
        }
    }

    onSettingsVisibleChanged: {
        if (root.settingsVisible) {
            root.selectedSection = 0;
            hyprSettings.reload();
            keyHandler.forceActiveFocus();
        }
    }

    HyprSettings {
        id: hyprSettings
    }

    component SettingsIconButton: Item {
        id: button

        property string glyph
        property color glyphColor: Theme.textMuted
        property bool active: false

        signal clicked

        implicitWidth: 30
        implicitHeight: 30

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: button.active ? Theme.surfaceActive : (buttonHover.hovered ? Theme.surfaceAlt : "transparent")

            Behavior on color {
                ColorAnimation {
                    duration: 80
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: button.active ? Theme.accent : button.glyphColor
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 16

            Behavior on color {
                ColorAnimation {
                    duration: 80
                }
            }
        }

        HoverHandler {
            id: buttonHover
        }

        TapHandler {
            cursorShape: Qt.PointingHandCursor
            onTapped: button.clicked()
        }
    }

    Item {
        id: keyHandler
        anchors.fill: parent
        focus: root.settingsVisible

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.close();
                event.accepted = true;
            }
        }
    }

    // ── Backdrop ────────────────────────────────────────────────────────────
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Theme.black
        opacity: root.settingsVisible ? 0.55 : 0

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        // Taps on child items can still reach this handler, so only dismiss
        // when the tap is actually outside the card.
        TapHandler {
            onTapped: eventPoint => {
                const cardPos = backdrop.mapFromItem(card, 0, 0);
                const x = eventPoint.position.x;
                const y = eventPoint.position.y;
                const inside = x >= cardPos.x && y >= cardPos.y && x <= cardPos.x + card.width && y <= cardPos.y + card.height;
                if (!inside)
                    root.close();
            }
        }
    }

    // ── Window card ─────────────────────────────────────────────────────────
    Rectangle {
        id: card

        readonly property int outerMargin: 24

        width: Math.min(parent.width - outerMargin * 2, 980)
        height: Math.min(parent.height - outerMargin * 2, 640)
        anchors.centerIn: parent
        radius: 12
        color: Theme.background
        border.color: Theme.border
        border.width: 1
        clip: true

        opacity: root.settingsVisible ? 1 : 0
        scale: root.settingsVisible ? 1 : 0.97

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        Behavior on scale {
            Anim {
                type: Anim.DefaultSpatial
            }
        }

        // Consume clicks on the card so they don't close the window.
        TapHandler {}

        // ── Header ──────────────────────────────────────────────────────────
        Item {
            id: header
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: 20
                rightMargin: 12
                topMargin: 14
            }
            height: 44

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰒓"
                    color: Theme.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Settings"
                    color: Theme.text
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.weight: Font.Bold
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: badgeText.width + 16
                    height: 20
                    radius: 10
                    color: Theme.surfaceSubtle

                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        text: "Hyprland"
                        color: Theme.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                spacing: 2

                SettingsIconButton {
                    glyph: "󰑓"
                    active: hyprSettings.loading
                    onClicked: hyprSettings.reload()
                }

                SettingsIconButton {
                    glyph: "󰅖"
                    onClicked: root.close()
                }
            }
        }

        Rectangle {
            id: headerDivider
            anchors {
                left: parent.left
                right: parent.right
                top: header.bottom
                topMargin: 12
            }
            height: 1
            color: Theme.border
        }

        // ── Footer ──────────────────────────────────────────────────────────
        Rectangle {
            id: footerDivider
            anchors {
                left: parent.left
                right: parent.right
                bottom: footer.top
            }
            height: 1
            color: Theme.border
        }

        Item {
            id: footer
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: 20
                rightMargin: 20
                bottomMargin: 6
            }
            height: 32

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - escHint.width - 16
                text: "Read-only  ·  " + hyprSettings.displayDir + (hyprSettings.loading && hyprSettings.sections.length > 0 ? "  ·  refreshing…" : "")
                color: Theme.textFaint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                elide: Text.ElideMiddle
            }

            Row {
                id: escHint
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                spacing: 6

                Rectangle {
                    width: escLabel.width + 12
                    height: 18
                    radius: 4
                    color: Theme.surfaceSubtle

                    Text {
                        id: escLabel
                        anchors.centerIn: parent
                        text: "Esc"
                        color: Theme.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "to close"
                    color: Theme.textGhost
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                }
            }
        }

        // ── Sidebar + content ───────────────────────────────────────────────
        Rectangle {
            id: sidebar
            anchors {
                left: parent.left
                top: headerDivider.bottom
                bottom: footerDivider.top
            }
            width: 226
            color: Theme.surface

            ListView {
                id: sectionList
                anchors.fill: parent
                anchors.margins: 8
                clip: true
                spacing: 2
                model: hyprSettings.sections
                currentIndex: root.selectedSection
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

                delegate: Rectangle {
                    id: sectionRow
                    required property var modelData
                    required property int index

                    width: sectionList.width - 12
                    height: 36
                    radius: 6
                    color: "transparent"

                    // Selection and hover are separate opacity layers so the
                    // hover fade doesn't flash the target colour on its first
                    // or last frame.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.selection
                        opacity: sectionRow.index === root.selectedSection ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 80
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.surfaceAlt
                        opacity: sectionRow.index !== root.selectedSection && sectionHover.containsMouse ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 80
                            }
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 18
                        radius: 1
                        color: Theme.accent
                        opacity: sectionRow.index === root.selectedSection ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 80
                            }
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sectionRow.modelData.icon
                            color: sectionRow.index === root.selectedSection ? Theme.accent : Theme.textDisabled
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16

                            Behavior on color {
                                ColorAnimation {
                                    duration: 80
                                }
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sectionRow.modelData.title
                            color: sectionRow.index === root.selectedSection ? Theme.text : Theme.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.weight: sectionRow.index === root.selectedSection ? Font.Medium : Font.Normal

                            Behavior on color {
                                ColorAnimation {
                                    duration: 80
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: sectionHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedSection = sectionRow.index
                    }
                }
            }
        }

        Rectangle {
            anchors.left: sidebar.right
            anchors.top: headerDivider.bottom
            anchors.bottom: footerDivider.top
            width: 1
            color: Theme.border
        }

        Item {
            id: content
            anchors {
                left: sidebar.right
                right: parent.right
                top: headerDivider.bottom
                bottom: footerDivider.top
            }

            Item {
                id: contentHeader
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    leftMargin: 22
                    rightMargin: 22
                }
                height: 54

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.activeSection ? root.activeSection.icon : "󰒓"
                        color: Theme.accent
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.activeSection ? root.activeSection.title : "Settings"
                        color: Theme.text
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.settingCount > 0
                        text: root.settingCount + " entries"
                        color: Theme.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                }
            }

            Rectangle {
                id: errorBanner
                visible: hyprSettings.error !== ""
                anchors {
                    left: parent.left
                    right: parent.right
                    top: contentHeader.bottom
                    leftMargin: 22
                    rightMargin: 22
                    topMargin: 2
                }
                height: visible ? errorText.implicitHeight + 18 : 0
                radius: 6
                color: Theme.dangerSurface
                border.color: Theme.dangerBorder
                border.width: 1

                Text {
                    id: errorText
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        leftMargin: 10
                        rightMargin: 10
                        topMargin: 9
                    }
                    text: hyprSettings.error
                    color: Theme.errorSoft
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
            }

            ListView {
                id: settingsList
                anchors {
                    left: parent.left
                    right: parent.right
                    top: errorBanner.visible ? errorBanner.bottom : contentHeader.bottom
                    bottom: parent.bottom
                    leftMargin: 22
                    rightMargin: 22
                    bottomMargin: 8
                }
                clip: true
                model: root.contentRows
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

                delegate: Item {
                    id: rowDelegate
                    required property var modelData
                    required property int index

                    width: settingsList.width - 14
                    height: modelData.kind === "group" ? 36 : 32

                    readonly property bool hasValue: modelData.kind === "row" && modelData.value !== undefined && modelData.value !== ""

                    Text {
                        visible: rowDelegate.modelData.kind === "group"
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 8
                        text: rowDelegate.modelData.kind === "group" ? rowDelegate.modelData.title : ""
                        color: Theme.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        font.letterSpacing: 1
                    }

                    Item {
                        visible: rowDelegate.modelData.kind === "row"
                        anchors.fill: parent

                        Text {
                            id: rowLabel
                            anchors.verticalCenter: parent.verticalCenter
                            width: rowDelegate.hasValue ? Math.min(235, parent.width * 0.42) : parent.width
                            text: rowDelegate.modelData.kind === "row" ? rowDelegate.modelData.label : ""
                            color: Theme.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }

                        Text {
                            anchors.left: rowLabel.right
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 20
                            text: rowDelegate.hasValue ? rowDelegate.modelData.value : ""
                            color: Theme.textDim
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: hyprSettings.loading && hyprSettings.sections.length === 0
                text: "Reading Hyprland configuration…"
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
            }

            Text {
                anchors.centerIn: parent
                visible: !hyprSettings.loading && hyprSettings.error === "" && hyprSettings.sections.length === 0
                text: "No Hyprland settings found in " + hyprSettings.displayDir
                color: Theme.textMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
            }
        }
    }
}

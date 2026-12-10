pragma ComponentBehavior: Bound
import "../../../theme"

import Quickshell
import Quickshell.Io
import QtQuick
import "../animations"

PanelWindow {
    id: root
    required property ShellScreen targetScreen
    required property int barHeight
    required property var clockWidget

    screen: targetScreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: barHeight + 300
    color: "transparent"
    exclusiveZone: 0

    // Calendar view state
    property date today: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()

    function shiftMonth(delta) {
        const d = new Date(root.viewYear, root.viewMonth + delta, 1);
        root.viewYear = d.getFullYear();
        root.viewMonth = d.getMonth();
    }

    // Weather state
    property string weatherTemp: "--°C"
    property string weatherWind: "-- km/h"
    property string weatherHumidity: "--%"
    property int weatherCode: -1
    property bool weatherLoading: true

    function weatherIcon(code) {
        if (code === 0)
            return "󰖙";
        if (code === 1 || code === 2)
            return "󰖕";
        if (code === 3)
            return "󰖐";
        if (code >= 45 && code <= 48)
            return "󰖑";
        if (code >= 51 && code <= 67)
            return "󰖗";
        if (code >= 71 && code <= 77)
            return "󰼶";
        if (code >= 80 && code <= 82)
            return "󰖘";
        if (code >= 85 && code <= 86)
            return "󰼶";
        if (code >= 95 && code <= 99)
            return "󰖓";
        return "󰖑";
    }

    function weatherDesc(code) {
        if (code === 0)
            return "Clear sky";
        if (code === 1)
            return "Mostly clear";
        if (code === 2)
            return "Partly cloudy";
        if (code === 3)
            return "Overcast";
        if (code >= 45 && code <= 48)
            return "Foggy";
        if (code >= 51 && code <= 55)
            return "Drizzle";
        if (code >= 61 && code <= 67)
            return "Rainy";
        if (code >= 71 && code <= 77)
            return "Snowy";
        if (code >= 80 && code <= 82)
            return "Rain showers";
        if (code >= 85 && code <= 86)
            return "Snow showers";
        if (code >= 95 && code <= 99)
            return "Thunderstorm";
        return "Unknown";
    }

    Process {
        id: weatherReader
        command: ["curl", "-s", "https://api.open-meteo.com/v1/forecast?latitude=42.5987&longitude=-5.5671&current=temperature_2m,weathercode,windspeed_10m,relativehumidity_2m&timezone=Europe/Madrid"]

        property string buffer: ""

        stdout: SplitParser {
            onRead: function (line) {
                weatherReader.buffer += line;
            }
        }

        onRunningChanged: {
            if (!running) {
                try {
                    const data = JSON.parse(weatherReader.buffer);
                    const current = data.current;
                    root.weatherTemp = Math.round(current.temperature_2m) + "°C";
                    root.weatherCode = current.weathercode;
                    root.weatherWind = Math.round(current.windspeed_10m) + " km/h";
                    root.weatherHumidity = current.relativehumidity_2m + "%";
                    root.weatherLoading = false;
                } catch (e) {
                    console.log("weather parse error:", e);
                }
                weatherReader.buffer = "";
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            root.today = new Date();
            root.viewYear = root.today.getFullYear();
            root.viewMonth = root.today.getMonth();
            weatherReader.running = true;
        }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: weatherReader.running = true
    }

    Item {
        anchors.fill: parent

        // click outside the calendar card to close the popout
        MouseArea {
            anchors.fill: parent
            onClicked: root.clockWidget.closeCalendar()
        }

        Rectangle {
            id: calendarPopout
            width: 390
            // Size to content so months spanning 6 weeks don't overflow,
            // while keeping the original height for 4/5-week months
            height: Math.max(calendarColumn.implicitHeight + 2 * 12, 230)
            y: 0
            anchors.horizontalCenter: parent.horizontalCenter
            radius: 8
            color: Theme.background
            border.color: Theme.border
            border.width: 1
            clip: true
            transformOrigin: Item.Top

            Behavior on height {
                Anim {
                    type: Anim.FastEffects
                }
            }

            // consume clicks on the card so they don't close the popout
            MouseArea {
                anchors.fill: parent
            }

            // close as soon as the cursor leaves the card
            HoverHandler {
                id: cardHover
                onHoveredChanged: {
                    if (hovered)
                        cardCloseTimer.stop();
                    else
                        cardCloseTimer.restart();
                }
            }

            Timer {
                id: cardCloseTimer
                interval: 150
                onTriggered: root.clockWidget.closeCalendar()
            }

            scale: root.visible ? 1 : 0
            Behavior on scale {
                Anim {
                    type: Anim.DefaultSpatial
                }
            }

            opacity: root.visible ? 1 : 0
            Behavior on opacity {
                Anim {
                    type: Anim.FastEffects
                }
            }

            Column {
                id: calendarColumn
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                // Month + year header
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDateTime(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                    color: Theme.text
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                Row {
                    width: parent.width
                    spacing: 12

                    // ── Left: calendar ───────────────────────────────────
                    Item {
                        id: calendarArea
                        width: calendarColumnLeft.implicitWidth
                        height: calendarColumnLeft.implicitHeight

                        Column {
                            id: calendarColumnLeft
                            spacing: 6

                            Grid {
                                columns: 7
                                // Match the day grid spacing so the weekday
                                // labels line up with their column.
                                spacing: 3

                                Repeater {
                                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                                    delegate: Text {
                                        required property string modelData
                                        width: 34
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData
                                        color: Theme.textMuted
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                    }
                                }
                            }

                            Grid {
                                id: dayGrid
                                columns: 7
                                spacing: 3

                                property int viewYear: root.viewYear
                                property int viewMonth: root.viewMonth
                                property bool viewingCurrentMonth: viewYear === root.today.getFullYear() && viewMonth === root.today.getMonth()
                                property int todayNum: root.today.getDate()
                                property int daysInMonth: new Date(viewYear, viewMonth + 1, 0).getDate()
                                property int firstWeekday: (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7
                                property int totalCells: firstWeekday + daysInMonth

                                Repeater {
                                    model: dayGrid.totalCells
                                    delegate: Item {
                                        required property int index
                                        width: 34
                                        height: 28

                                        property int dayNum: index - dayGrid.firstWeekday + 1
                                        property bool isDay: index >= dayGrid.firstWeekday
                                        property bool isToday: isDay && dayGrid.viewingCurrentMonth && dayNum === dayGrid.todayNum

                                        // Scalloped seal badge marking the current day
                                        Canvas {
                                            id: todayBadge
                                            anchors.centerIn: parent
                                            width: 27
                                            height: 27
                                            visible: parent.isToday
                                            antialiasing: true
                                            renderStrategy: Canvas.Immediate

                                            onVisibleChanged: if (visible)
                                                requestPaint()

                                            onPaint: {
                                                const ctx = getContext("2d");
                                                ctx.reset();
                                                ctx.clearRect(0, 0, width, height);

                                                const cx = width / 2;
                                                const cy = height / 2;
                                                const lobes = 8;
                                                const maxRadius = width / 2 - 1;
                                                // Gentle radial wave: smaller amplitude
                                                // keeps the badge soft and nearly round.
                                                const wave = 0.07;
                                                const steps = 180;

                                                ctx.beginPath();
                                                for (let i = 0; i <= steps; i++) {
                                                    const a = (i / steps) * Math.PI * 2;
                                                    const r = maxRadius * (1 - wave + wave * Math.cos(lobes * a));
                                                    const x = cx + r * Math.cos(a);
                                                    const y = cy + r * Math.sin(a);
                                                    if (i === 0)
                                                        ctx.moveTo(x, y);
                                                    else
                                                        ctx.lineTo(x, y);
                                                }
                                                ctx.closePath();
                                                ctx.fillStyle = Theme.textBright;
                                                ctx.fill();
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            // Digits sit slightly above the font-box
                                            // centre; nudge them down to centre the ink.
                                            anchors.verticalCenterOffset: parent.isToday ? 0.5 : 0
                                            text: parent.isDay ? parent.dayNum : ""
                                            color: parent.isToday ? Theme.background : Theme.text
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 14
                                            font.weight: parent.isToday ? Font.Bold : Font.Normal
                                        }
                                    }
                                }
                            }
                        }

                        // Swipe left/right over the calendar to change months
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                            property real pressX: 0
                            property real pressY: 0

                            onPressed: function (mouse) {
                                pressX = mouse.x;
                                pressY = mouse.y;
                            }

                            onReleased: function (mouse) {
                                const dx = mouse.x - pressX;
                                const dy = mouse.y - pressY;
                                if (Math.abs(dx) > 40 && Math.abs(dx) > Math.abs(dy) * 1.5)
                                    root.shiftMonth(dx < 0 ? 1 : -1);
                            }
                        }
                    }

                    // ── Vertical divider ─────────────────────────────────
                    Rectangle {
                        width: 1
                        height: calendarColumnLeft.implicitHeight
                        color: Theme.border
                    }

                    // ── Right: weather ───────────────────────────────────
                    Column {
                        spacing: 10
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            visible: root.weatherLoading
                            text: "Loading\nweather..."
                            color: Theme.textGhost
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Column {
                            visible: !root.weatherLoading
                            spacing: 8

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.weatherIcon(root.weatherCode)
                                color: Theme.yellow
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 32
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.weatherTemp
                                color: Theme.text
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 22
                                font.weight: Font.Bold
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.weatherDesc(root.weatherCode)
                                color: Theme.textMuted
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }

                            Rectangle {
                                width: 80
                                height: 1
                                color: Theme.border
                                anchors.horizontalCenter: parent.horizontalCenter
                            }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6
                                Text {
                                    text: "󰖝"
                                    color: Theme.accent
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: root.weatherWind
                                    color: Theme.textSecondary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6
                                Text {
                                    text: ""
                                    color: Theme.accent
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: root.weatherHumidity
                                    color: Theme.textSecondary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

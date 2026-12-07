pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool dnd: false
    property Notification current: null
    property var queue: []
    property int holds: 0   // > 0 while a clock card is hovered
    property int maxQueue: 5
    property int defaultTimeout: 5000

    readonly property alias popups: server.trackedNotifications
    readonly property int queuedCount: queue.length

    // Snapshots of everything that has arrived, so the notification center can
    // keep showing it after the live notification has expired/been dismissed.
    property var history: []
    property int maxHistory: 50
    readonly property int historyCount: history.length
    property int _historySeq: 0

    function addHistory(n) {
        if (!n)
            return;
        const entry = {
            key: root._historySeq++,
            appName: n.appName,
            appIcon: n.appIcon,
            image: n.image,
            summary: n.summary,
            body: n.body,
            urgency: n.urgency,
            time: Date.now()
        };
        const h = root.history.slice();
        h.unshift(entry);
        if (h.length > root.maxHistory)
            h.length = root.maxHistory;
        root.history = h;
    }

    function removeHistory(key) {
        root.history = root.history.filter(e => e.key !== key);
    }

    function clearHistory() {
        root.history = [];
    }

    // How long the current notification should stay before auto-dismissing.
    // -1 means "keep it until it is closed" (critical / client asked for that).
    function timeoutFor(n) {
        if (!n)
            return -1;
        if (n.urgency === NotificationUrgency.Critical)
            return -1;
        if (n.resident)
            return -1;
        if (n.expireTimeout === 0)
            return -1;   // client explicitly asked for "never expire"
        if (n.expireTimeout > 0)
            return n.expireTimeout;
        return root.defaultTimeout;   // -1 / unspecified: use our default
    }

    function arm() {
        const n = root.current;
        revertTimer.stop();
        if (!n) {
            advance();
            return;
        }
        const timeout = root.timeoutFor(n);
        if (timeout > 0 && root.holds === 0) {
            revertTimer.interval = timeout;
            revertTimer.restart();
        }
    }

    // pull the next queued notification into view
    function advance() {
        if (root.current !== null || root.queue.length === 0)
            return;
        const q = root.queue.slice();
        root.current = q.shift();
        root.queue = q;
    }

    function enqueue(n) {
        if (root.dnd) {
            n.expire();
            return;
        }
        if (root.current === null && root.queue.length === 0) {
            root.current = n;
            return;
        }
        const q = root.queue.slice();
        if (q.length >= root.maxQueue) {
            const dropped = q.shift();
            if (dropped)
                dropped.expire();
        }
        q.push(n);
        root.queue = q;
    }

    function dismissCurrent() {
        const n = root.current;
        if (!n)
            return;
        root.current = null;   // moves on to the queue before the close signal
        n.dismiss();
    }

    onCurrentChanged: arm()
    onHoldsChanged: arm()
    onDndChanged: {
        if (!root.dnd)
            return;
        // don't leave notifications tracked forever while DND is on
        const q = root.queue;
        root.queue = [];
        for (let i = 0; i < q.length; ++i)
            q[i].expire();
        if (root.current) {
            const n = root.current;
            root.current = null;
            n.expire();
        }
    }

    Timer {
        id: revertTimer
        onTriggered: {
            const n = root.current;
            if (!n)
                return;
            root.current = null;
            n.expire();   // drops it from trackedNotifications
        }
    }

    Connections {
        target: root.current
        function onClosed() {
            root.current = null;
        }
    }

    Process {
        id: soundProc
        command: ["paplay", "/usr/share/sounds/freedesktop/stereo/message.oga"]
    }

    function playSound() {
        if (!soundProc.running)
            soundProc.running = true;
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            root.addHistory(n);
            if (root.dnd) {
                n.expire();
                return;
            }
            if (!(n.hints && n.hints["suppress-sound"]))
                root.playSound();
            root.enqueue(n);
        }
    }
}

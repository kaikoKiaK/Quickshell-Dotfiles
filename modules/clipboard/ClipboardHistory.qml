pragma Singleton

import QtQuick
import Quickshell
import "logic.js" as Logic

// Session clipboard history. Entries are kept newest-first and deduplicated.
// Nothing is written to disk, so sensitive clipboard contents do not persist.
Singleton {
    id: root

    property var entries: []
    property int maxEntries: 50

    Component.onCompleted: capture(Quickshell.clipboardText)

    Connections {
        target: Quickshell
        function onClipboardTextChanged() {
            root.capture(Quickshell.clipboardText);
        }
    }

    function capture(text) {
        var next = Logic.addEntry(entries, text, maxEntries);
        if (next !== entries)
            entries = next;
    }

    function copy(text) {
        if (text === undefined || text === null)
            return;
        var value = String(text);
        Quickshell.clipboardText = value;
        capture(value);
    }

    function filtered(query) {
        return Logic.results(entries, query);
    }

    function clear() {
        entries = [];
    }
}

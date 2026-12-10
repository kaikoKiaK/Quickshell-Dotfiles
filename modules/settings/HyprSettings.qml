pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Reads the user's Hyprland Lua config through a small Lua collector script
// and exposes it as sections/groups/rows for the settings window.
Item {
    id: root

    readonly property string configDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = (xdg && xdg.length > 0) ? xdg : ((Quickshell.env("HOME") || "") + "/.config");
        return base + "/hypr";
    }

    readonly property string displayDir: {
        const home = Quickshell.env("HOME") || "";
        return (home.length > 0 && root.configDir.startsWith(home)) ? "~" + root.configDir.slice(home.length) : root.configDir;
    }

    readonly property string scriptPath: Quickshell.shellPath("modules/settings/scripts/read-hypr.lua")

    property bool loading: false
    property string error: ""
    property var sections: []

    function reload() {
        if (hyprProcess.running)
            return;
        root.error = "";
        root.loading = true;
        hyprProcess.running = true;
    }

    Process {
        id: hyprProcess
        command: ["lua", root.scriptPath, root.configDir]

        stdout: StdioCollector {
            id: hyprOutput
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: hyprError
            waitForEnd: true
        }

        onExited: function (exitCode) {
            root.loading = false;

            if (exitCode !== 0) {
                const message = hyprError.text.trim();
                root.error = message.length > 0 ? message : "Could not read Hyprland settings.";
                return;
            }

            try {
                const parsed = JSON.parse(hyprOutput.text);
                root.sections = parsed.sections || [];
                root.error = parsed.error || "";
            } catch (e) {
                root.sections = [];
                root.error = "Could not parse Hyprland settings: " + e;
            }
        }
    }
}

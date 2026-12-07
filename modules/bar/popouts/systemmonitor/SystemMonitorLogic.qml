pragma Singleton
import "../../../theme"

import Quickshell

// Stateless/stateful helpers for SystemMonitorPopout.
// State lives on the popout; every function that needs it receives the
// popout as its first argument. Process handles (statsReader, killProcess)
// are passed in explicitly so this file owns no runtime objects.
Singleton {
    id: logic

    // ── UI sync ──────────────────────────────────────────────────────
    function syncPopupHover(popout) {
        popout.cpuMemoryWidget.popupHovered = popout.popoutHovered || popout.dialogOpen;
    }

    // ── Formatting / colours ─────────────────────────────────────────
    function clampPercent(value) {
        return Math.max(0, Math.min(100, value));
    }

    function cpuColor(popout, value) {
        if (value >= 80)
            return popout.accentRed;
        if (value >= 50)
            return popout.accentOrange;
        return popout.accentGreen;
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

    function groupColor(popout, name) {
        const palette = [popout.accentGreen, popout.accentBlue, Theme.mauve, popout.accentOrange, Theme.pink, Theme.green];
        let hash = 0;
        const text = String(name);
        for (let i = 0; i < text.length; i++)
            hash = (hash * 31 + text.charCodeAt(i)) & 0x7fffffff;
        return palette[hash % palette.length];
    }

    // ── Filtering / sorting / grouping ───────────────────────────────
    function filteredGroups(popout) {
        const query = popout.filterText.trim().toLowerCase();
        const base = query.length > 0 ? popout.allGroups : popout.processGroups;
        if (query.length === 0)
            return base;
        return base.filter(group => group.displayName.toLowerCase().indexOf(query) >= 0);
    }

    function toggleGroup(popout, name) {
        const next = Object.assign({}, popout.expandedGroups);
        next[name] = !next[name];
        popout.expandedGroups = next;
    }

    function groupSorter(popout, a, b) {
        const aPinned = popout.pinnedGroups[a.name] === true;
        const bPinned = popout.pinnedGroups[b.name] === true;
        if (aPinned !== bPinned)
            return aPinned ? -1 : 1;
        if (aPinned) {
            const aIndex = popout.pinnedOrder.indexOf(a.name);
            const bIndex = popout.pinnedOrder.indexOf(b.name);
            if (aIndex !== bIndex)
                return aIndex - bIndex;
        }
        return b.cpu - a.cpu || b.mem - a.mem;
    }

    function applyGroupOrder(popout) {
        const sorted = popout.allGroups.slice().sort((a, b) => logic.groupSorter(popout, a, b));
        popout.allGroups = sorted;

        // Keep the default view focused on programs that actually use
        // something (about 20 MB RSS or any measurable CPU), but never hide
        // a pinned row. The program filter still searches the full list.
        let visible = sorted.filter(group => group.cpu >= 0.1 || group.mem >= 20 || popout.pinnedGroups[group.name] === true);
        if (visible.length === 0)
            visible = sorted.slice(0, 12);
        popout.processGroups = visible;
    }

    function togglePin(popout, name) {
        const nextPinned = Object.assign({}, popout.pinnedGroups);
        let nextOrder = popout.pinnedOrder.slice();

        if (nextPinned[name] === true) {
            delete nextPinned[name];
            nextOrder = nextOrder.filter(item => item !== name);
        } else {
            nextPinned[name] = true;
            nextOrder.push(name);
        }

        popout.pinnedGroups = nextPinned;
        popout.pinnedOrder = nextOrder;
        logic.applyGroupOrder(popout);
    }

    function rebuildGroups(popout, processes) {
        const grouped = {};

        for (let i = 0; i < processes.length; i++) {
            const proc = processes[i];
            const key = String(proc.name || "unknown").toLowerCase();
            let group = grouped[key];
            if (!group) {
                group = {
                    name: key,
                    displayName: logic.prettyName(proc.name || "unknown"),
                    icon: logic.groupIcon(proc.name),
                    color: logic.groupColor(popout, key),
                    cpu: 0,
                    mem: 0,
                    count: 0,
                    processes: []
                };
                grouped[key] = group;
            }
            group.processes.push(proc);
            group.cpu += proc.cpu;
            group.mem += proc.memMb;
            group.count += 1;
        }

        const groups = Object.keys(grouped).map(key => grouped[key]);
        groups.sort((a, b) => logic.groupSorter(popout, a, b));
        for (let i = 0; i < groups.length; i++)
            groups[i].processes.sort((a, b) => b.cpu - a.cpu || b.memMb - a.memMb);

        popout.allGroups = groups;
        logic.applyGroupOrder(popout);
    }

    // ── Kill confirmation ────────────────────────────────────────────
    function askKill(popout, proc) {
        popout.pendingKillPid = proc.pid;
        popout.pendingKillName = logic.prettyName(proc.name);
    }

    function cancelKill(popout) {
        popout.pendingKillPid = -1;
        popout.pendingKillName = "";
    }

    function confirmKill(popout, process) {
        if (popout.pendingKillPid < 0)
            return;
        process.targetPid = popout.pendingKillPid;
        popout.pendingKillPid = -1;
        popout.pendingKillName = "";
        process.running = false;
        Qt.callLater(() => process.running = true);
    }

    // ── Metrics collection ───────────────────────────────────────────
    function ingestCpuLine(popout, text) {
        const parts = text.trim().split(/\s+/);
        if (parts.length < 5 || parts[0] !== "cpu")
            return;

        let total = 0;
        for (let i = 1; i <= 8 && i < parts.length; i++)
            total += parseFloat(parts[i]) || 0;

        const idle = (parseFloat(parts[4]) || 0) + (parseFloat(parts[5]) || 0);

        if (popout._cpuBaseline && total > popout._prevCpuTotal) {
            const diffTotal = total - popout._prevCpuTotal;
            const diffIdle = idle - popout._prevCpuIdle;
            popout.cpuPercent = logic.clampPercent(((diffTotal - diffIdle) / diffTotal) * 100);
        }

        popout._prevCpuTotal = total;
        popout._prevCpuIdle = idle;
        popout._cpuBaseline = true;
    }

    function resetCpuBaseline(popout) {
        popout._cpuBaseline = false;
    }

    function refresh(reader) {
        if (reader.running)
            return;
        reader.running = true;
    }

    function forceRefresh(reader) {
        reader.running = false;
        Qt.callLater(() => reader.running = true);
    }
}

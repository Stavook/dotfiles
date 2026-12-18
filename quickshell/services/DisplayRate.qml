pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property var monitor: Hyprland.focusedMonitor?.lastIpcObject ?? null
    readonly property var modes: {
        const best = {};
        for (const mode of monitor?.availableModes ?? []) {
            const m = mode.match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
            if (!m || +m[1] !== monitor.width || +m[2] !== monitor.height) continue;
            const hz = Math.round(+m[3]);
            if (!best[hz] || +m[3] > best[hz].rate) best[hz] = { rate: +m[3], mode: mode.slice(0, -2) };
        }
        return Object.values(best).sort((a, b) => a.rate - b.rate);
    }
    readonly property var labels: modes.map(m => Math.round(m.rate) + " Hz")
    property int chosen: -1
    property string pending: ""
    readonly property int index: {
        if (chosen >= 0 && chosen < modes.length) return chosen;
        let best = 0;
        for (let i = 1; i < modes.length; i++)
            if (Math.abs(modes[i].rate - monitor.refreshRate) < Math.abs(modes[best].rate - monitor.refreshRate)) best = i;
        return best;
    }

    function set(i) {
        root.chosen = i;
        root.pending = root.modes[i].mode;
        apply.restart();
    }

    function refresh() { Hyprland.refreshMonitors() }

    onMonitorChanged: if (!apply.running && !settle.running) chosen = -1

    Timer {
        id: apply
        interval: 700
        onTriggered: {
            settle.restart();
            Quickshell.execDetached(["sh", "-c",
                `mkdir -p "$HOME/.local/state/hypr" && echo "$1" > "$HOME/.local/state/hypr/mode" && hyprctl reload`, "sh", root.pending]);
        }
    }

    Timer {
        id: settle
        interval: 1500
        onTriggered: { root.chosen = -1; root.refresh(); }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" || event.name === "monitoradded") root.refresh();
        }
    }
}

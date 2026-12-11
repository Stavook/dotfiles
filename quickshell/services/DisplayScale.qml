pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property var presets: [1, 1.25, 1.5, 1.75, 2]
    readonly property var labels: presets.map(p => p + "x")
    property real current: 1
    property int chosen: -1
    readonly property int index: {
        if (chosen >= 0) return chosen;
        let best = 0;
        for (let i = 1; i < presets.length; i++)
            if (Math.abs(presets[i] - current) < Math.abs(presets[best] - current)) best = i;
        return best;
    }

    function set(i) {
        root.chosen = i;
        apply.restart();
    }

    function refresh() { query.running = true }

    Timer {
        id: apply
        interval: 700
        onTriggered: Quickshell.execDetached(["sh", "-c",
            `mkdir -p "$HOME/.local/state/hypr" && echo ${root.presets[root.chosen]} > "$HOME/.local/state/hypr/scale" && hyprctl reload`])
    }

    Process {
        id: query
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const mons = JSON.parse(text);
                    const m = mons.find(m => m.focused) ?? mons[0];
                    if (m) root.current = m.scale;
                    if (!apply.running) root.chosen = -1;
                } catch (e) {}
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" || event.name === "monitoradded") query.running = true;
        }
    }
}

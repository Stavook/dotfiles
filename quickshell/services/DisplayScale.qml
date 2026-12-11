pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property var presets: [1, 1.25, 1.5, 1.75, 2]
    readonly property var labels: presets.map(p => Math.round(p * 100) + "%")
    property real current: 1
    readonly property int index: {
        let best = 0;
        for (let i = 1; i < presets.length; i++)
            if (Math.abs(presets[i] - current) < Math.abs(presets[best] - current)) best = i;
        return best;
    }

    function set(i) {
        const v = presets[i];
        root.current = v;
        Quickshell.execDetached(["sh", "-c",
            `mkdir -p "$HOME/.local/state/hypr" && echo ${v} > "$HOME/.local/state/hypr/scale" && hyprctl reload`]);
    }

    function refresh() { query.running = true }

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

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property string label: ""
    property string name: ""
    property var layouts: []
    property int index: -1

    function shorten(code) {
        if (code === "us" || code === "gb") return "EN";
        return code.slice(0, 2).toUpperCase();
    }

    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }

    function select(i) {
        root.index = i;
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]);
    }

    Process {
        id: query
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kbs = JSON.parse(text).keyboards;
                    const main = kbs.find(k => k.main) ?? kbs[0];
                    if (!main) return;
                    root.layouts = main.layout.split(",").map(c => root.shorten(c.trim()));
                    root.index = main.active_layout_index;
                    root.label = root.layouts[root.index] ?? "";
                    root.name = main.active_keymap;
                } catch (e) {}
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") query.running = true;
        }
    }
}

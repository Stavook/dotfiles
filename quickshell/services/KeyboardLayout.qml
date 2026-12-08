pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Active layout of the main keyboard, as a short label (EN, GR).
Singleton {
    id: root
    property string label: ""

    function shorten(name) {
        if (name.startsWith("English")) return "EN";
        if (name.startsWith("Greek")) return "GR";
        return name.slice(0, 2).toUpperCase();
    }

    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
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
                    if (main) root.label = root.shorten(main.active_keymap);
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

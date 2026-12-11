pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property int percent: 0

    function change(step) {
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "-e4", "-n2", "set", step > 0 ? "5%+" : "5%-"]);
        readTimer.restart();
    }

    function set(fraction) {
        const p = Math.max(1, Math.min(100, Math.round(fraction * 100)));
        root.percent = p;
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "-e4", "-n2", "set", p + "%"]);
        readTimer.restart();
    }

    Process {
        id: read
        command: ["brightnessctl", "-c", "backlight", "-e4", "-m"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                root.available = parts.length >= 4 && parts[1] === "backlight";
                if (root.available) root.percent = parseInt(parts[3]);
            }
        }
    }

    Timer { id: readTimer; interval: 300; onTriggered: read.running = true }
    Timer { interval: 5000; running: root.available; repeat: true; onTriggered: read.running = true }
}

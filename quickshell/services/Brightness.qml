pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property int percent: 0

    function change(step) {
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", step > 0 ? "5%+" : "5%-"]);
        readTimer.restart();
    }

    Process {
        id: read
        command: ["brightnessctl", "-c", "backlight", "-m"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                root.available = parts.length >= 4 && parts[1] === "backlight";
                if (root.available) root.percent = parseInt(parts[3]);
            }
        }
    }

    Timer { id: readTimer; interval: 100; onTriggered: read.running = true }
    Timer { interval: 5000; running: root.available; repeat: true; onTriggered: read.running = true }
}

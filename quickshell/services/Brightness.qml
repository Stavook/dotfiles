pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen backlight through brightnessctl. `available` is false on machines
// without a screen backlight (the desktop), so the bar item hides there.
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
                // device,class,current,percent%,max
                const parts = text.trim().split(",");
                root.available = parts.length >= 4 && parts[1] === "backlight";
                if (root.available) root.percent = parseInt(parts[3]);
            }
        }
    }

    Timer { id: readTimer; interval: 100; onTriggered: read.running = true }
    Timer { interval: 5000; running: root.available; repeat: true; onTriggered: read.running = true }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int bars: 24
    readonly property int range: 8
    readonly property int steps: 8
    readonly property var palette: [Theme.blue, Theme.green, Theme.yellow, Theme.orange, Theme.red]
    property int users: 0
    property bool available: false
    property var levels: Array(bars).fill(0)

    function colorAt(t) {
        const p = t * (palette.length - 1);
        const i = Math.min(Math.floor(p), palette.length - 2);
        const f = p - i;
        const a = palette[i], b = palette[i + 1];
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1);
    }

    function acquire() { users += 1 }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0) levels = Array(bars).fill(0);
    }

    readonly property string config: [
        "[general]", `bars = ${bars}`, "framerate = 60", "autosens = 1",
        "[input]", "method = pulse", "source = auto",
        "[output]", "method = raw", "raw_target = /dev/stdout", "data_format = ascii",
        `ascii_max_range = ${range * steps}`, "bar_delimiter = 59", "frame_delimiter = 10",
        "[smoothing]", "noise_reduction = 70"
    ].join("\n")

    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.available = code === 0
    }

    Process {
        running: root.available && root.users > 0
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/quickshell-cava.conf\"; printf '%s\\n' \"$1\" > \"$f\"; PULSE_LATENCY_MSEC=30 exec cava -p \"$f\"", "sh", root.config]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(s => s !== "").map(Number);
                if (v.length === root.bars) root.levels = v;
            }
        }
    }
}

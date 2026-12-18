import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property bool active: false
    property string input: "method = pulse\nsource = auto"
    readonly property int range: 1000
    readonly property int gap: 350
    property var recent: []
    property real average: 0
    property real peak: 0
    property real last: 0
    signal beat()

    readonly property string config: [
        "[general]", "bars = 4", "framerate = 60", "autosens = 1",
        "lower_cutoff_freq = 40", "higher_cutoff_freq = 160",
        "[input]", input,
        "[output]", "method = raw", "raw_target = /dev/stdout", "data_format = ascii", "channels = mono",
        `ascii_max_range = ${range}`, "bar_delimiter = 59", "frame_delimiter = 10",
        "[smoothing]", "noise_reduction = 10"
    ].join("\n")

    function hear(bass) {
        const rise = recent.length > 0 ? bass - Math.min(...recent) : 0;
        const now = Date.now();
        if (bass > average * 1.15 && rise > peak * 0.18 && rise > range * 0.05 && now - last >= gap) {
            last = now;
            beat();
        }
        recent = recent.concat([bass]).slice(-4);
        average += (bass - average) * 0.02;
        peak = Math.max(bass, peak * 0.995);
    }

    onActiveChanged: {
        recent = [];
        average = 0;
        peak = 0;
        last = 0;
    }

    Process {
        running: root.active
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/quickshell-cava-beat.conf\"; printf '%s\\n' \"$1\" > \"$f\"; PULSE_LATENCY_MSEC=30 exec cava -p \"$f\"", "sh", root.config]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(s => s !== "").map(Number);
                if (v.length > 0) root.hear(Math.max(...v));
            }
        }
    }
}

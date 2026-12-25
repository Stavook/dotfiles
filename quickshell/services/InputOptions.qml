pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var values: ({ sensitivity: 0, accel_profile: "adaptive", repeat_rate: 25, repeat_delay: 600 })
    property string mouse: ""
    property string keyboard: ""
    readonly property var sensitivities: Array.from({ length: 21 }, (_, i) => (i - 10) / 10)
    readonly property var repeats: including([15, 20, 25, 30, 35, 40, 50, 60], values.repeat_rate)
    readonly property var delays: including([150, 200, 250, 300, 400, 500, 600, 800], values.repeat_delay)
    readonly property int sensitivity: Math.max(0, Math.min(20, Math.round(values.sensitivity * 10) + 10))
    readonly property bool accel: values.accel_profile !== "flat"

    function including(list, value) { return [...new Set([...list, value])].sort((a, b) => a - b) }

    function signed(value) { return value > 0 ? "+" + value.toFixed(1) : value.toFixed(1) }

    function set(key, value) {
        root.values = Object.assign({}, root.values, { [key]: value });
        apply.restart();
    }

    function tidy(name) {
        if (/^at-translated/.test(name)) return "Keyboard";
        if (/touchpad/i.test(name)) return "Touchpad";
        const words = name.replace(/-\d+$/, "").split("-").filter(w => w !== "");
        return words.filter((w, i) => w !== words[i - 1])
            .map(w => w.length < 3 ? w.toUpperCase() : w[0].toUpperCase() + w.slice(1)).join(" ");
    }

    function refresh() { if (!apply.running) query.running = true }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/hypr/input"
        atomicWrites: true
        printErrors: false
    }

    Timer {
        id: apply
        interval: 150
        onTriggered: {
            const v = root.values;
            Quickshell.execDetached(["sh", "-c", 'hyprctl eval "$1" && hyprctl switchxkblayout all "$2"', "sh",
                `hl.config({ input = { sensitivity = ${v.sensitivity}, accel_profile = "${v.accel_profile}", repeat_rate = ${v.repeat_rate}, repeat_delay = ${v.repeat_delay} } })`,
                String(Math.max(0, KeyboardLayout.index))]);
            store.setText(Object.entries(v).map(e => e.join(" ")).join("\n") + "\n");
        }
    }

    Process {
        id: query
        command: ["sh", "-c", "for o in sensitivity accel_profile repeat_rate repeat_delay; do hyprctl getoption input:$o -j | tr -d '\\n'; echo; done; hyprctl devices -j | tr -d '\\n'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const lines = text.trim().split("\n").map(l => JSON.parse(l));
                    const next = {};
                    for (const o of lines.slice(0, 4)) {
                        next[o.option.split(":")[1]] = o.float ?? o.int ?? (o.str === "flat" ? "flat" : "adaptive");
                    }
                    root.values = next;
                    const main = lines[4].keyboards.find(k => k.main) ?? lines[4].keyboards[0];
                    root.keyboard = main ? root.tidy(main.name) : "";
                    root.mouse = lines[4].mice.length > 0 ? root.tidy(lines[4].mice[0].name) : "";
                } catch (e) {}
            }
        }
    }
}

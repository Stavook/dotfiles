pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var info: ({})
    property int chosenDpi: 0
    property int chosenRate: 0
    property int tries: 0
    readonly property bool available: dpis.length > 0 && rates.length > 0
    readonly property string name: (info.name ?? "").replace(/^Razer /, "").replace(/ \(.*\)$/, "")
    readonly property bool wireless: info.charge !== undefined
    readonly property int battery: Math.round((info.charge ?? 0) / 255 * 100)
    readonly property bool charging: info.charging === "1"
    readonly property int dpi: chosenDpi || Number(info.dpi ?? 0)
    readonly property int rate: chosenRate || Number(info.rate ?? 0)
    readonly property var dpis: {
        const max = Number(info.max ?? 0);
        const out = [];
        for (let d = 100; d <= max; d += d < 3200 ? 100 : d < 6400 ? 400 : 1600) out.push(d);
        if (max > 0) out.push(max, dpi);
        return [...new Set(out)].sort((a, b) => a - b);
    }
    readonly property var rates: (info.rates ?? "").split(" ").map(Number).filter(r => r > 0).sort((a, b) => a - b)

    function setDpi(i) {
        chosenDpi = dpis[i];
        apply.restart();
    }
    function setRate(i) {
        chosenRate = rates[i];
        apply.restart();
    }
    function refresh() { if (!apply.running && !write.running) read.running = true }
    function take(text) {
        const next = {};
        for (const line of text.trim().split("\n")) {
            const cut = line.indexOf(" ");
            if (cut > 0) next[line.slice(0, cut)] = line.slice(cut + 1);
        }
        if (next.dpi) root.info = next;
    }

    Component.onCompleted: {
        const saved = store.text().trim().split(" ");
        if (saved.length !== 2) {
            read.running = true;
            return;
        }
        write.command = [read.command[0], "set", ...saved];
        write.running = true;
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/quickshell/mouse"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }

    Timer {
        id: apply
        interval: 400
        onTriggered: {
            if (write.running) {
                restart();
                return;
            }
            store.setText(root.dpi + " " + root.rate + "\n");
            write.command = [read.command[0], "set", String(root.dpi), String(root.rate)];
            write.running = true;
        }
    }

    Timer {
        id: again
        interval: 5000
        onTriggered: write.running = true
    }

    Process {
        id: read
        command: [Quickshell.shellDir + "/scripts/razer-mouse.sh"]
        stdout: StdioCollector { onStreamFinished: root.take(text) }
    }

    Process {
        id: write
        stdout: StdioCollector { onStreamFinished: root.take(text) }
        onExited: code => {
            if (apply.running) return;
            if (code === 0) {
                root.chosenDpi = 0;
                root.chosenRate = 0;
                root.tries = 0;
            } else if (root.tries < 5) {
                root.tries++;
                again.restart();
            }
        }
    }
}

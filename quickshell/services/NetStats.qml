pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int users: 0
    readonly property bool active: users > 0
    property string iface: ""
    property real down: 0
    property real up: 0
    property real received: 0
    property real sent: 0
    property real ping: -2
    property var replies: []
    readonly property real loss: replies.length > 0 ? replies.filter(r => !r).length / replies.length : -1
    property var dns: []
    property string ip: ""
    property var last: null

    function acquire() { users += 1 }
    function release() {
        users = Math.max(0, users - 1);
        if (users === 0) {
            last = null; down = 0; up = 0; ping = -2; replies = [];
        }
    }

    function reply(ok) {
        replies = replies.concat([ok]).slice(-30);
    }

    function size(b) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++; }
        return (i === 0 ? Math.round(b) : b.toFixed(b < 10 ? 2 : b < 100 ? 1 : 0)) + " " + u[i];
    }

    function rate(b) {
        if (b < 1024) return Math.round(b) + " B/s";
        if (b < 1024 * 1024) return (b / 1024).toFixed(b < 10240 ? 1 : 0) + " KB/s";
        return (b / 1048576).toFixed(b < 10485760 ? 2 : 1) + " MB/s";
    }

    onActiveChanged: {
        retry.stop();
        pingProc.running = active;
        if (active) infoProc.running = true;
    }
    onIfaceChanged: if (active && iface !== "") infoProc.running = true

    Process {
        running: root.active
        command: ["sh", "-c", "while :; do i=$(awk '$2==\"00000000\"{print $1; exit}' /proc/net/route); "
            + "l=$(sed 's/:/ /' /proc/net/dev | awk -v i=\"$i\" '$1==i{print $2, $10}'); "
            + "echo \"$(date +%s%3N) ${i:--} ${l:-0 0}\"; sleep 1; done"]
        stdout: SplitParser {
            onRead: line => {
                const [t, i, rx, tx] = line.trim().split(/\s+/);
                const now = { t: Number(t), i: i === "-" ? "" : i, rx: Number(rx), tx: Number(tx) };
                root.iface = now.i;
                root.received = now.rx;
                root.sent = now.tx;
                const p = root.last;
                if (p && p.i === now.i && now.i !== "" && now.t > p.t) {
                    const s = (now.t - p.t) / 1000;
                    root.down = Math.max(0, (now.rx - p.rx) / s);
                    root.up = Math.max(0, (now.tx - p.tx) / s);
                } else {
                    root.down = 0; root.up = 0;
                }
                root.last = now;
            }
        }
    }

    Process {
        id: pingProc
        command: ["ping", "-O", "-n", "-i", "2", "-W", "2", "1.1.1.1"]
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/time=([\d.]+)/);
                if (m) { root.ping = Number(m[1]); root.reply(true); }
                else if (line.startsWith("no answer")) { root.ping = -1; root.reply(false); }
            }
        }
        onExited: if (root.active) { root.ping = -1; root.reply(false); retry.start(); }
    }

    Timer {
        id: retry
        interval: 2000
        onTriggered: if (root.active) pingProc.running = true
    }

    Process {
        id: infoProc
        command: ["sh", "-c", "i=$(awk '$2==\"00000000\"{print $1; exit}' /proc/net/route); "
            + "if [ -n \"$i\" ]; then "
            + "a=$(ip -4 -o addr show dev \"$i\" | awk '{split($4,x,\"/\"); print x[1]; exit}'); "
            + "d=$(resolvectl dns \"$i\" 2>/dev/null | sed 's/^[^:]*: *//'); fi; "
            + "[ -z \"$d\" ] && d=$(awk '$1==\"nameserver\" && $2!~/^127\\./{print $2}' /etc/resolv.conf); "
            + "echo ${a:--} $d"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/\s+/);
                root.ip = f[0] && f[0] !== "-" ? f[0] : "";
                root.dns = f.slice(1).filter(x => x !== "");
            }
        }
    }
}

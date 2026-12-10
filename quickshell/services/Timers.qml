pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var timers: []
    property real now: Date.now()
    property bool ringing: false

    function stopAlarm() {
        ringing = false;
        alarmLimit.stop();
        player.running = false;
    }
    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

    readonly property var active: timers.filter(t => !t.done && !t.paused)
    readonly property bool anyDone: timers.some(t => t.done)
    readonly property bool allPaused: timers.length > 0 && timers.every(t => t.paused || t.done)
    readonly property var next: active.length ? active.reduce((a, b) => a.end < b.end ? a : b) : null

    function left(t) {
        if (t.done) return 0;
        if (t.paused) return t.remaining;
        return Math.max(0, t.end - now);
    }

    function format(ms) {
        const total = Math.ceil(ms / 1000);
        const h = Math.floor(total / 3600);
        const m = Math.floor(total % 3600 / 60);
        const s = total % 60;
        const pad = n => String(n).padStart(2, "0");
        return h > 0 ? `${h}:${pad(m)}:${pad(s)}` : `${m}:${pad(s)}`;
    }

    function short(seconds) {
        if (seconds % 3600 === 0) return `${seconds / 3600}h`;
        if (seconds >= 3600) return `${Math.floor(seconds / 3600)}h${Math.floor(seconds % 3600 / 60)}`;
        if (seconds % 60 === 0) return `${seconds / 60}m`;
        if (seconds > 60) return `${Math.floor(seconds / 60)}m${seconds % 60}s`;
        return `${seconds}s`;
    }

    function parse(text) {
        let seconds = 0;
        const words = [];
        for (const word of text.trim().split(/\s+/)) {
            if (word === "") continue;
            let m;
            if ((m = word.match(/^(\d+):(\d{1,2}):(\d{1,2})$/)))
                seconds += +m[1] * 3600 + +m[2] * 60 + +m[3];
            else if ((m = word.match(/^(\d+):(\d{1,2})$/)))
                seconds += +m[1] * 60 + +m[2];
            else if ((m = word.match(/^(?:(\d+(?:\.\d+)?)h)?(?:(\d+(?:\.\d+)?)m(?:in)?)?(?:(\d+)s)?$/i)) && (m[1] || m[2] || m[3]))
                seconds += (+m[1] || 0) * 3600 + (+m[2] || 0) * 60 + (+m[3] || 0);
            else if ((m = word.match(/^(\d+)h(\d+)$/i)))
                seconds += +m[1] * 3600 + +m[2] * 60;
            else if ((m = word.match(/^\d+(?:\.\d+)?$/)) && seconds === 0)
                seconds += +word * 60;
            else
                words.push(word);
        }
        return { seconds: Math.round(seconds), label: words.join(" ") };
    }

    function addText(text) {
        const p = parse(text);
        if (p.seconds <= 0) return false;
        add(p.seconds, p.label);
        return true;
    }

    function add(seconds, label) {
        const t = {
            id: Date.now() + Math.random(),
            label: label ?? "",
            duration: seconds * 1000,
            end: Date.now() + seconds * 1000,
            remaining: seconds * 1000,
            paused: false,
            done: false
        };
        timers = [...timers, t];
        save();
    }

    function update(id, change) {
        timers = timers.map(t => t.id === id ? Object.assign({}, t, change(t)) : t);
        save();
    }

    function toggle(id) {
        update(id, t => {
            if (t.done) return { done: false, paused: false, end: Date.now() + t.duration, remaining: t.duration };
            if (t.paused) return { paused: false, end: Date.now() + t.remaining };
            return { paused: true, remaining: Math.max(0, t.end - Date.now()) };
        });
    }

    function extend(id, seconds) {
        update(id, t => {
            if (t.done) return seconds > 0 ? { done: false, paused: false, end: Date.now() + seconds * 1000, remaining: seconds * 1000 } : {};
            const ms = seconds * 1000;
            if (t.paused) return { remaining: Math.max(1000, t.remaining + ms) };
            return { end: Math.max(Date.now() + 1000, t.end + ms) };
        });
    }

    function remove(id) {
        timers = timers.filter(t => t.id !== id);
        save();
    }

    function clearDone() {
        timers = timers.filter(t => !t.done);
        save();
    }

    function finish(t) {
        const name = t.label !== "" ? t.label : short(Math.round(t.duration / 1000));
        const quoted = "'" + name.replace(/\\/g, "\\\\").replace(/'/g, "\\'") + "'";
        Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.Notify",
            "Timer", "0", "alarm-clock", "Timer done", quoted, "[]", "{'urgency': <byte 2>}", "0"]);
        ringing = true;
        player.running = true;
        alarmLimit.restart();
    }

    function tick() {
        now = Date.now();
        const due = timers.filter(t => !t.done && !t.paused && t.end <= now);
        if (due.length === 0) return;
        timers = timers.map(t => due.includes(t) ? Object.assign({}, t, { done: true }) : t);
        due.forEach(finish);
        save();
    }

    function save() {
        store.setText(JSON.stringify({ timers: timers }));
    }

    Process {
        id: player
        command: ["pw-play", root.sound]
        onExited: if (root.ringing) running = true
    }

    Timer {
        id: alarmLimit
        interval: 10000
        onTriggered: root.stopAlarm()
    }

    Timer {
        interval: 250
        running: root.active.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/quickshell/timers.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.timers = d.timers ?? [];
                Qt.callLater(root.tick);
            } catch (e) {}
        }
    }

    IpcHandler {
        target: "timer"
        function add(text: string): void { root.addText(text) }
        function silence(): void { root.stopAlarm() }
        function clear(): void { root.timers = []; root.save(); }
    }
}

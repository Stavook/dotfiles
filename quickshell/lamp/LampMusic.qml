pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Lampo
import qs.services

Singleton {
    id: root

    property int mode: 0
    readonly property bool on: mode > 0
    property var base: null
    property bool playing: Mpris.players.values.some(p => p.isPlaying
        && (p.identity.toLowerCase() === "spotify" || p.dbusName.toLowerCase().includes("spotify")))
    readonly property bool running: on && playing && Lamp.connected && Lamp.on && Cava.available
    readonly property bool wantsMusic: mode === 2 && base !== null && Lamp.connected && Lamp.on
    readonly property bool pulsing: running && mode === 2 && Lamp.music
    readonly property int bright: base ? base.bright : Lamp.bright

    property int frames: 0
    property real pitchSum: 0
    property real loudSum: 0
    property var pitchRange: null
    property var loudRange: null
    property bool colorTurn: false

    property real spot: 0.5
    property real spotTarget: 0.5
    property real level: 0.5
    property real levelTarget: 0.5
    property real lastBeat: 0
    property int ticks: 0
    property int sentBright: -1
    property string sentColor: ""

    function set(v) {
        mode = v;
        if (v === 0) restore();
    }
    function setBright(v) {
        if (base) base = Object.assign({}, base, { bright: Math.round(Math.max(1, Math.min(100, v))) });
        if (!running) Lamp.setBright(v);
    }
    function drop() {
        if (!base) return;
        base = null;
        mode = 0;
    }
    function release() {
        if (!base) return;
        const bright = base.bright;
        drop();
        if (Lamp.on) Lamp.setBright(bright);
    }
    function restore() {
        if (!base || !Lamp.connected || !Lamp.on) return;
        const old = base;
        base = null;
        Lamp.setScene(old);
        if (old.flow > 0) Lamp.setFlow(old.flow);
    }

    function tint(at) {
        const color = Cava.colorAt(at);
        return {
            hue: Math.round(Math.max(0, color.hsvHue) * 359),
            sat: Math.round((1 - Math.pow(1 - color.hsvSaturation, 3)) * 100)
        };
    }
    function pulse() {
        const since = Date.now() - lastBeat;
        let share;
        if (since < 1500) {
            share = 0.4 + 0.6 * Math.max(0, 1 - since / 480);
            level = (share - 0.25) / 0.75;
        } else {
            level += (levelTarget - level) * 0.15;
            share = 0.25 + 0.75 * level;
        }
        const bright = Math.max(1, Math.round(base.bright * share));
        const fade = Lamp.fade;
        Lamp.fade = 0;
        if (bright !== sentBright) {
            sentBright = bright;
            Lamp.setBright(bright);
        }
        if (ticks % 4 === 1) {
            spot += (spotTarget - spot) * 0.2;
            const color = tint(spot);
            const key = color.hue + " " + color.sat;
            if (key !== sentColor) {
                sentColor = key;
                Lamp.setColor(color.hue, color.sat);
            }
        }
        ticks += 1;
        Lamp.fade = fade;
    }

    function follow(range, x) {
        if (!range) return { low: x, high: x };
        return {
            low: Math.min(x, range.low + (x - range.low) * 0.04),
            high: Math.max(x, range.high + (x - range.high) * 0.04)
        };
    }
    function place(range, x, least) {
        const span = Math.max(least, range.high - range.low);
        return Math.max(0, Math.min(1, 0.5 + (x - (range.low + range.high) / 2) / span));
    }

    function listen(levels) {
        let total = 0, weighted = 0;
        levels.forEach((v, i) => { total += v; weighted += v * i; });
        frames += 1;
        loudSum += total;
        pitchSum += weighted;
    }
    function step() {
        if (frames === 0) return;
        const loud = loudSum / frames / (Cava.bars * Cava.range * Cava.steps);
        const pitch = loudSum > 0 ? pitchSum / loudSum / (Cava.bars - 1) : -1;
        frames = 0;
        loudSum = 0;
        pitchSum = 0;

        let hue = Lamp.hue, sat = Lamp.sat;
        levelTarget = 0;
        if (pitch >= 0) {
            pitchRange = follow(pitchRange, pitch);
            loudRange = follow(loudRange, loud);
            levelTarget = place(loudRange, loud, 0.1);
            spotTarget = place(pitchRange, pitch, 0.1);
            const color = tint(spotTarget);
            hue = color.hue;
            sat = color.sat;
        }
        if (pulsing) return;
        const bright = Math.max(1, Math.round(base.bright * (0.25 + 0.75 * levelTarget)));

        const turn = Math.abs(hue - Lamp.hue);
        const takeColor = Lamp.white || Lamp.flow !== 0;
        const colorOff = pitch >= 0 && (takeColor || Math.min(turn, 360 - turn) > 4 || Math.abs(sat - Lamp.sat) > 4);
        const brightOff = Math.abs(bright - Lamp.bright) > 2;
        const fade = Lamp.fade;
        Lamp.fade = 1000;
        if (colorOff && (takeColor || colorTurn || !brightOff)) {
            Lamp.setColor(hue, sat);
            colorTurn = false;
        } else if (brightOff) {
            Lamp.setBright(bright);
            colorTurn = true;
        }
        Lamp.fade = fade;
    }

    onRunningChanged: {
        if (running) {
            if (!base) base = Object.assign({ bright: Lamp.bright, flow: Lamp.flow }, Lamp.white ? { ct: Lamp.ct } : { hue: Lamp.hue, sat: Lamp.sat });
            frames = 0;
            loudSum = 0;
            pitchSum = 0;
            pitchRange = null;
            loudRange = null;
            Cava.acquire();
        } else {
            Cava.release();
            settle.restart();
        }
    }

    onWantsMusicChanged: if (Lamp.connected) Lamp.setMusic(wantsMusic)
    onPulsingChanged: {
        lastBeat = 0;
        ticks = 0;
        sentBright = -1;
        sentColor = "";
        spot = spotTarget;
        level = levelTarget;
    }

    Beat {
        active: root.pulsing
        onBeat: {
            root.lastBeat = Date.now();
            root.pulse();
            envelope.restart();
        }
    }
    Timer { id: envelope; interval: 60; running: root.pulsing; repeat: true; onTriggered: root.pulse() }

    Connections {
        target: Cava
        enabled: root.running
        function onLevelsChanged() { root.listen(Cava.levels) }
    }
    Connections {
        target: Lamp
        function onOnChanged() { settle.restart() }
        function onConnectedChanged() { settle.restart() }
        function onMusicFailed(message) {
            console.warn("lamp music:", message);
            if (root.mode === 2) root.mode = 1;
        }
    }
    Timer { interval: 1200; running: root.running; repeat: true; onTriggered: root.step() }
    Timer { id: settle; interval: 2000; onTriggered: if (!root.running) root.restore() }
}

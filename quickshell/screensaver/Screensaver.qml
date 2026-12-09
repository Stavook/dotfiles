import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.widgets

// Screensaver: digital rain in the accent color behind a pixel-art S, on
// every monitor. hypridle starts it after a few idle minutes; any key or mouse
// movement ends it (after a short grace so the motion that ended idleness
// doesn't count). `qs ipc call screensaver start|stop`.
Scope {
    id: root
    property bool active: false
    property CloseOnSwitch closer: CloseOnSwitch { active: root.active; onSwitched: root.stop() }
    property bool armed: false        // input only dismisses after the grace

    function start() {
        if (active) return;
        armed = false;
        active = true;
        grace.restart();
    }
    function stop() { active = false; }

    Timer { id: grace; interval: 1200; onTriggered: root.armed = true }

    IpcHandler {
        target: "screensaver"
        function start(): void { root.start() }
        function stop(): void { root.stop() }
    }

    // The S, 14x14. Body cells get a bevel (lit top-left edges, shaded
    // bottom-right), a two-cell extrusion down-right and a black outline.
    readonly property var glyph: [
        "..##########..",
        ".############.",
        "####......####",
        "####......####",
        "####..........",
        "#####.........",
        ".###########..",
        "..###########.",
        ".........#####",
        "..........####",
        "####......####",
        "####......####",
        ".############.",
        "..##########.."
    ]
    readonly property int depth: 2
    // [{x, y, kind}] with kind: body, lit, shade, side, outline.
    readonly property var pixels: {
        const on = (x, y) => y >= 0 && y < glyph.length && x >= 0 && x < glyph[y].length && glyph[y][x] === "#";
        const side = (x, y) => { for (let d = 1; d <= depth; d++) if (on(x - d, y - d)) return true; return false; };
        const out = [];
        const h = glyph.length, w = glyph[0].length;
        for (let y = -1; y < h + depth + 1; y++)
            for (let x = -1; x < w + depth + 1; x++) {
                let kind = "";
                if (on(x, y)) {
                    if (!on(x, y - 1) || !on(x - 1, y)) kind = "lit";
                    else if (!on(x, y + 1) || !on(x + 1, y)) kind = "shade";
                    else kind = "body";
                } else if (side(x, y)) kind = "side";
                else {
                    for (let dy = -1; dy <= 1 && !kind; dy++)
                        for (let dx = -1; dx <= 1 && !kind; dx++)
                            if (on(x + dx, y + dy) || side(x + dx, y + dy)) kind = "outline";
                }
                if (kind) out.push({ x: x + 1, y: y + 1, kind: kind });
            }
        return out;
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.active
            color: "black"
            WlrLayershell.namespace: "quickshell-screensaver"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }

            // Digital rain: one falling head per column, trails fade out.
            Canvas {
                id: rain
                anchors.fill: parent
                readonly property int cell: 18
                readonly property string glyphs: "アイウエオカキクケコサシスセソタチツテトナニヌネノ0123456789ABCDEF#$%&<>[]{}"
                property var drops: []
                renderStrategy: Canvas.Threaded

                onWidthChanged: reset()
                onAvailableChanged: reset()
                function reset() {
                    if (!available) return;
                    const cols = Math.ceil(width / cell);
                    drops = Array.from({ length: cols }, () => Math.floor(Math.random() * -40));
                    const ctx = getContext("2d");
                    if (ctx) { ctx.fillStyle = "black"; ctx.fillRect(0, 0, width, height); }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(0, 0, 0, 0.10)";
                    ctx.fillRect(0, 0, width, height);
                    ctx.font = `bold ${cell - 4}px "${Theme.font}"`;
                    for (let i = 0; i < drops.length; i++) {
                        const y = drops[i] * cell;
                        if (y >= 0) {
                            const ch = glyphs[Math.floor(Math.random() * glyphs.length)];
                            ctx.fillStyle = Math.random() < 0.08 ? String(Theme.foreground) : String(Theme.accent);
                            ctx.fillText(ch, i * cell, y);
                        }
                        if (y > height && Math.random() > 0.975) drops[i] = 0;
                        else drops[i]++;
                    }
                }

                Timer {
                    interval: 60
                    running: root.active
                    repeat: true
                    onTriggered: rain.requestPaint()
                }
                Connections {
                    target: root
                    function onActiveChanged() { if (root.active) rain.reset() }
                }
            }

            // Scanlines.
            Column {
                anchors.fill: parent
                opacity: 0.25
                spacing: 2
                Repeater {
                    model: Math.ceil(win.height / 4)
                    Rectangle { width: win.width; height: 2; color: "black" }
                }
            }

            // The pixel-art S; it drifts slowly to avoid burn-in, and a glint
            // sweeps across it now and then.
            Item {
                id: art
                readonly property int cell: 20
                readonly property int span: 14 + root.depth + 2
                property real fx: 0.5
                property real fy: 0.45
                property int glint: -100          // diagonal (x + y) being lit
                width: span * cell
                height: span * cell
                x: fx * (win.width - width)
                y: fy * (win.height - height)
                Behavior on x { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
                Behavior on y { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
                Timer {
                    interval: 20000; running: root.active; repeat: true
                    onTriggered: { art.fx = 0.15 + Math.random() * 0.7; art.fy = 0.15 + Math.random() * 0.7; }
                }
                Timer {
                    interval: 45; running: root.active; repeat: true
                    onTriggered: art.glint = art.glint > art.span * 2 + 60 ? -4 : art.glint + 1
                }

                Repeater {
                    model: root.pixels
                    Rectangle {
                        required property var modelData
                        readonly property var p: modelData
                        readonly property bool glinting: (p.kind === "body" || p.kind === "lit" || p.kind === "shade")
                            && Math.abs(p.x + p.y - art.glint) <= 1
                        // A black cell with the pixel inset by 1px, so the
                        // letter reads as pixels and the rain never shows through.
                        x: p.x * art.cell
                        y: p.y * art.cell
                        width: art.cell
                        height: art.cell
                        color: "black"
                        Rectangle {
                            visible: parent.p.kind !== "outline"
                            anchors.fill: parent
                            anchors.margins: 1
                            color: parent.glinting ? Theme.foreground
                                 : parent.p.kind === "lit" ? Qt.lighter(Theme.accent, 1.35)
                                 : parent.p.kind === "shade" ? Qt.darker(Theme.accent, 1.45)
                                 : parent.p.kind === "side" ? Qt.darker(Theme.accent, 2.6)
                                 : Theme.accent
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.BlankCursor
                onPositionChanged: if (root.armed) root.stop()
                onPressed: root.stop()
                onWheel: root.stop()
            }
            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true
                Keys.onPressed: e => { root.stop(); e.accepted = true; }
                Connections {
                    target: root
                    function onActiveChanged() { if (root.active) keyCatcher.forceActiveFocus() }
                }
            }
        }
    }
}

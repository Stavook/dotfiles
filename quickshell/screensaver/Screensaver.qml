import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.widgets

// Screensaver: digital rain in the accent color behind a blocky clock, on
// every monitor. hypridle starts it after a few idle minutes; any key or mouse
// movement ends it (after a short grace so the motion that ended idleness
// doesn't count). `qs ipc call screensaver start|stop`.
Scope {
    id: root
    property bool active: false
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

    SystemClock { id: clock; precision: SystemClock.Seconds }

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
            WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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

            // Clock in a blocky panel; it drifts slowly to avoid burn-in.
            Panel {
                id: clockPanel
                title: "standby"
                badge: Qt.formatDateTime(clock.date, "ddd dd.MM.yyyy")
                padding: 24
                property real fx: 0.5
                property real fy: 0.45
                x: fx * (win.width - implicitWidth)
                y: fy * (win.height - implicitHeight)
                Behavior on x { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
                Behavior on y { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
                Timer {
                    interval: 20000; running: root.active; repeat: true
                    onTriggered: { clockPanel.fx = 0.15 + Math.random() * 0.7; clockPanel.fy = 0.15 + Math.random() * 0.7; }
                }

                ColumnLayout {
                    spacing: 4
                    Label {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        font.pixelSize: 110
                        font.bold: true
                        font.letterSpacing: 6
                        color: Theme.accent
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "> SYSTEM IDLE " + Qt.formatDateTime(clock.date, "ss") + (clock.date.getSeconds() % 2 ? " █" : " _")
                        font.pixelSize: 16
                        font.letterSpacing: 3
                        color: Theme.dimFg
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

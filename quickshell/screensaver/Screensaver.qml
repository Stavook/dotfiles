import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.widgets

Scope {
    id: root
    property bool active: false
    property CloseOnSwitch closer: CloseOnSwitch { active: root.active; onSwitched: root.stop() }
    property bool armed: false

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

    function luma(c) { return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b; }
    readonly property bool lightTheme: luma(Theme.background) > luma(Theme.foreground)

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

            ShaderEffect {
                id: view
                readonly property int pixel: 4
                property real began: 0
                property real time: 0
                property vector2d grid: Qt.vector2d(Math.max(1, Math.ceil(win.width / pixel)), Math.max(1, Math.ceil(win.height / pixel)))
                property color base: Qt.darker(root.lightTheme ? Theme.foreground : Theme.darkerBg, root.lightTheme ? 6 : 1)
                property color accent: Theme.accent
                property color hot: root.lightTheme ? Theme.background : Theme.foreground
                property color cool: Theme.blue
                property color dust: Theme.magenta
                property color fur: Qt.hsva(Math.max(0, Theme.muted.hsvHue), Math.min(0.2, Theme.muted.hsvSaturation), 0.62, 1)
                width: grid.x * pixel
                height: grid.y * pixel
                blending: false
                fragmentShader: Qt.resolvedUrl("donkey.frag.qsb")
                layer.enabled: root.active
                layer.smooth: false
                layer.textureSize: Qt.size(grid.x, grid.y)

                Timer {
                    interval: 33
                    running: root.active
                    repeat: true
                    onRunningChanged: if (running) { view.began = Date.now(); view.time = 0; }
                    onTriggered: view.time = (Date.now() - view.began) / 1000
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

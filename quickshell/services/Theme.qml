pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var c: ({})

    readonly property color background: c.background ?? "black"
    readonly property color foreground: c.foreground ?? "white"
    readonly property color accent: c.accent ?? "gray"
    readonly property color muted: c.muted ?? "gray"
    readonly property color dimFg: c.dimFg ?? "gray"
    readonly property color surface: c.surface ?? "black"
    readonly property color darkBg: c.darkBg ?? "black"
    readonly property color darkerBg: c.darkerBg ?? "black"
    readonly property color selection: c.selection ?? "gray"
    readonly property color red: c.red ?? "gray"
    readonly property color orange: c.orange ?? "gray"
    readonly property color green: c.green ?? "gray"
    readonly property color yellow: c.yellow ?? "gray"
    readonly property color blue: c.blue ?? "gray"
    readonly property color magenta: c.magenta ?? "gray"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "lucide"
    readonly property int fontSize: 18
    readonly property int barFontSize: 18
    readonly property int titleSize: 18
    readonly property int textSize: 16
    readonly property int labelSize: 16
    readonly property int barHeight: 25
    readonly property int menuWidth: 340
    readonly property int rowHeight: 22
    readonly property int radius: 0
    readonly property int border: 1
    readonly property int shadow: 3
    readonly property int titleHeight: 22
    readonly property int gap: 8
    readonly property int anim: 220

    function alpha(col, a) {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    FileView {
        path: Quickshell.env("GREETER_DATA") ? Quickshell.env("GREETER_DATA") + "/colors.json"
                                             : Quickshell.env("HOME") + "/.cache/iris-quickshell-colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.c = JSON.parse(text());
            } catch (e) {
                console.warn("Theme: bad colors file", e);
            }
        }
    }
}

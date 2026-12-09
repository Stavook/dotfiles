pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colors come from Aether (aether/custom/quickshell/colors.json renders to
// ~/.cache/aether-quickshell-colors.json). The file is watched, so a new
// Aether theme recolors the shell live. Nothing here hardcodes a palette:
// until the file loads, everything falls back to neutral grays.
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

    // Shared look.
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "lucide"
    readonly property int fontSize: 18      // dropdowns and popups, same as the bar
    readonly property int barFontSize: 18   // the bar, as in the old waybar
    readonly property int barHeight: 25   // same as the old waybar
    // Blocky look: square corners, solid borders, hard offset shadows.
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
        path: Quickshell.env("HOME") + "/.cache/aether-quickshell-colors.json"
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

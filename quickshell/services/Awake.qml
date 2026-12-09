pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keep-awake switch. While on, every bar holds a Wayland idle inhibitor, so
// hypridle never starts the screensaver, locks or suspends. The screen itself
// never turns off (hypridle has no DPMS step). Remembered across restarts in
// ~/.local/state/quickshell/awake.
Singleton {
    id: root
    property bool on: false

    function toggle() { on = !on; store.setText(on ? "1" : "0"); }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/quickshell/awake"
        printErrors: false
        onLoaded: root.on = text().trim() === "1"
    }

    IpcHandler {
        target: "awake"
        function toggle(): void { root.toggle() }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Layers that take the keyboard (menus, launcher, keybind sheet, polkit,
// screensaver) hide workspace switches from Hyprland's focus history. When one
// closes and the mouse isn't over a window, Hyprland refocuses the last window
// it remembers, which jumps back to the workspace the layer was opened on.
// `KeyGrab` calls arm() on close if the workspace changed while it was open;
// any jump in the next moment is undone.
Singleton {
    id: root
    property int target: 0

    function arm(id) {
        if (id <= 0) return;   // special workspaces: leave alone
        target = id;
        window.restart();
    }

    Timer { id: window; interval: 400 }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const now = Hyprland.focusedWorkspace?.id ?? 0;
            if (!window.running || now === root.target) return;
            window.stop();
            Hyprland.dispatch(`hl.dsp.focus({ workspace = ${root.target} })`);
        }
    }
}

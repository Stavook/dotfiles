import QtQuick
import Quickshell.Hyprland

// Overlays take the keyboard OnDemand, not Exclusive: with an exclusive grab
// Hyprland misses workspace switches made while it's open and, on close, jumps
// back to the window it last remembers (on the old workspace). OnDemand lets
// Hyprland follow the switch, but the overlay loses the keyboard, so it closes:
//   property CloseOnSwitch closer: CloseOnSwitch { active: root.open; onSwitched: root.open = false }
QtObject {
    id: root
    property bool active: false
    signal switched()

    property Connections conn: Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { if (root.active) root.switched() }
    }
}

import QtQuick
import Quickshell.Hyprland
import qs.services

// Put one in every layer that takes the keyboard, with `active` bound to the
// same condition as its keyboard focus. See FocusGuard.
QtObject {
    property bool active: false
    property int openedOn: 0

    onActiveChanged: {
        const ws = Hyprland.focusedWorkspace?.id ?? 0;
        if (active) openedOn = ws;
        else if (ws !== openedOn) FocusGuard.arm(ws);
    }
}

import QtQuick
import Quickshell.Hyprland

QtObject {
    id: root
    property bool active: false
    signal switched()

    property Connections conn: Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { if (root.active) root.switched() }
    }
}

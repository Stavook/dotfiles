import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Keep-awake toggle: coffee cup, accent while on. While on, this bar's window
// holds an idle inhibitor, so hypridle never fires (no screensaver, lock or
// suspend). Click toggles; also in the power menu and `qs ipc call awake toggle`.
BarButton {
    id: root
    required property var barWindow
    icon: ""
    tint: Awake.on ? Theme.accent : Theme.foreground
    onClicked: Awake.toggle()

    IdleInhibitor {
        window: root.barWindow
        enabled: Awake.on
    }
}

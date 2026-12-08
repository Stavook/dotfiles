import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: ""
    tint: Theme.accent
    active: menu.open
    onClicked: menu.toggle()

    function run(cmd) {
        menu.open = false;
        Quickshell.execDetached(cmd);
    }

    Dropdown {
        id: menu
        anchorItem: root
        ColumnLayout {
            width: 220
            spacing: 2
            MenuRow { icon: ""; text: "Lock"; onClicked: root.run(["loginctl", "lock-session"]) }
            MenuRow { icon: ""; text: "Log out"; onClicked: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"]) }
            MenuRow { icon: ""; text: "Suspend"; onClicked: root.run(["systemctl", "suspend"]) }
            MenuRow { icon: ""; text: "Reboot"; onClicked: root.run(["systemctl", "reboot"]) }
            MenuRow { icon: ""; text: "Shut down"; tint: Theme.red; onClicked: root.run(["systemctl", "poweroff"]) }
        }
    }
}

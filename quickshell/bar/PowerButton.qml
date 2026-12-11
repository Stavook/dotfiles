import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: ""
    hoverTint: Theme.orange
    Layout.rightMargin: 0
    onClicked: menu.toggle()

    function run(cmd) {
        menu.open = false;
        Quickshell.execDetached(cmd);
    }

    Dropdown {
        id: menu
        name: "power"
        anchorItem: root
        keyHandler: e => {
            const keys = { [Qt.Key_L]: lock, [Qt.Key_O]: logout, [Qt.Key_S]: suspend,
                           [Qt.Key_R]: reboot, [Qt.Key_P]: shutdown, [Qt.Key_A]: awake, [Qt.Key_Z]: saver };
            const row = keys[e.key];
            if (!row) return false;
            row.activate();
            return true;
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuRow { id: lock; icon: ""; text: "Lock"; onClicked: root.run(["loginctl", "lock-session"]) }
            MenuRow { id: logout; icon: ""; text: "Log out"; onClicked: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"]) }
            MenuRow { id: suspend; icon: ""; text: "Suspend"; onClicked: root.run(["systemctl", "suspend"]) }
            MenuRow { id: reboot; icon: ""; text: "Reboot"; onClicked: root.run(["systemctl", "reboot"]) }
            MenuRow { id: shutdown; icon: ""; text: "Shut down"; tint: Theme.red; onClicked: root.run(["systemctl", "poweroff"]) }

            Separator {}
            MenuRow {
                id: awake
                icon: ""
                text: "Keep awake"
                selected: Awake.on
                onClicked: Awake.toggle()
            }
            MenuRow { id: saver; icon: ""; text: "Screensaver"; onClicked: { menu.open = false; Quickshell.execDetached(["qs", "ipc", "call", "screensaver", "start"]); } }
        }
    }
}

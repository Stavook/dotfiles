import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: "\ue140"
    Layout.rightMargin: 0
    onClicked: menu.toggle()

    readonly property string up: {
        const minutes = Math.floor(parseFloat(uptime.text()) / 60) || 0;
        const d = Math.floor(minutes / 1440), h = Math.floor(minutes % 1440 / 60), m = minutes % 60;
        return d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m";
    }

    function run(cmd) {
        menu.open = false;
        Quickshell.execDetached(cmd);
    }

    FileView { id: host; path: "/proc/sys/kernel/hostname"; blockLoading: true; printErrors: false }
    FileView { id: uptime; path: "/proc/uptime"; blockLoading: true; printErrors: false }

    Dropdown {
        id: menu
        name: "power"
        anchorItem: root
        onOpenChanged: if (open) uptime.reload()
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

            MenuHeader {
                icon: "\ue140"
                title: host.text().trim() || "Power"
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatAction { id: lock; text: "Lock"; onClicked: root.run(["loginctl", "lock-session"]) }
                StatAction { id: suspend; text: "Suspend"; onClicked: root.run(["systemctl", "suspend"]) }
                StatAction { id: logout; text: "Log out"; onClicked: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"]) }
                StatAction { id: reboot; text: "Reboot"; onClicked: root.run(["systemctl", "reboot"]) }
                StatAction { id: saver; text: "Screensaver"; onClicked: root.run(["qs", "ipc", "call", "screensaver", "start"]) }
                StatAction { id: shutdown; text: "Shut down"; onClicked: root.run(["systemctl", "poweroff"]) }
                Stat { key: "up"; value: root.up }
                StatStep {
                    id: awake
                    key: "wake"
                    value: Awake.on ? "on" : "off"
                    options: ["off", "on"]
                    current: Awake.on ? 1 : 0
                    onPicked: Awake.toggle()
                }
            }
        }
    }
}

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
            const keys = { [Qt.Key_L]: lock, [Qt.Key_S]: suspend, [Qt.Key_O]: logout,
                           [Qt.Key_R]: reboot, [Qt.Key_P]: shutdown, [Qt.Key_A]: awake };
            const row = keys[e.key];
            if (e.isAutoRepeat && (row || [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key))) return true;
            if (!row) return false;
            menu.cursor = menu.rows().indexOf(row);
            menu.showCursor = true;
            menu.focusCursor();
            row.activate();
            return true;
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue140"
                title: host.text().trim() || "Power"
                Label { text: root.up; font.pixelSize: Theme.titleSize; font.bold: true }
            }
            Separator { Layout.topMargin: 10 }
            StatAction { id: lock; text: "Lock"; onClicked: root.run(["loginctl", "lock-session"]) }
            StatAction { id: suspend; text: "Suspend"; onClicked: root.run(["systemctl", "suspend"]) }
            ConfirmAction { id: logout; label: "Log out"; onConfirmed: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"]) }
            ConfirmAction { id: reboot; label: "Reboot"; onConfirmed: root.run(["systemctl", "reboot"]) }
            ConfirmAction { id: shutdown; label: "Shut down"; onConfirmed: root.run(["systemctl", "poweroff"]) }
            Separator { Layout.topMargin: 6 }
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

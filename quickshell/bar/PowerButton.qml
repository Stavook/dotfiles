import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.widgets

// Power menu (SUPER+X, `qs ipc call menu toggle power`): session actions,
// keep-awake, screensaver, and on machines with TLP (the laptop) the battery
// state and power profiles. Arrows + Enter, or the letter in [ ] directly.
BarButton {
    id: root
    icon: ""
    hoverTint: Theme.orange
    // Last item on the right: the icon ends 3px from the screen edge, like
    // the first workspace block on the left (6px padding minus 3).
    Layout.rightMargin: -3
    onClicked: menu.toggle()

    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: bat.isLaptopBattery && bat.isPresent
    readonly property bool charging: bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged
    property bool hasTlp: false
    property string profile: ""

    function run(cmd) {
        menu.open = false;
        Quickshell.execDetached(cmd);
    }

    // TLP profiles; the GPU mode file is kept for scripts on the laptop.
    function setProfile(name, gpu) {
        profile = name;
        profileStore.setText(name);
        Quickshell.execDetached(["sh", "-c", `pkexec tlp ${name} && echo ${gpu} > "$HOME/.cache/gpu-mode"`]);
    }

    Process {
        command: ["sh", "-c", "command -v tlp"]
        running: true
        onExited: code => root.hasTlp = code === 0
    }
    FileView {
        id: profileStore
        path: Quickshell.env("HOME") + "/.cache/tlp-profile"
        printErrors: false
        onLoaded: root.profile = text().trim()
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
            width: 200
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

            Separator { visible: root.hasTlp }
            Heading {
                visible: root.hasBattery
                text: {
                    const t = root.charging ? root.bat.timeToFull : root.bat.timeToEmpty;
                    if (!t) return root.charging ? "charging" : "on battery";
                    const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
                    return `${h}h ${m}m ${root.charging ? "to full" : "left"}`;
                }
            }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Performance"; selected: root.profile === "performance"; onClicked: root.setProfile("performance", "nvidia") }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Balanced"; selected: root.profile === "balanced"; onClicked: root.setProfile("balanced", "nvidia") }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Power saver"; selected: root.profile === "power-saver"; onClicked: root.setProfile("power-saver", "radeon") }
        }
    }

}

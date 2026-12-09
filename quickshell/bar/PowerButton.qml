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
    icon: ""
    hoverTint: Theme.orange
    // Last item on the right: 14 + 6 padding = the 20px the first workspace
    // number sits from the left edge.
    Layout.rightMargin: 14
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
        title: "power"
        badge: Quickshell.env("USER") + "@" + root.host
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
            width: 300
            spacing: 2

            Heading { text: "session" }
            MenuRow { id: lock; icon: ""; text: "Lock"; hint: "L"; onClicked: root.run(["loginctl", "lock-session"]) }
            MenuRow { id: logout; icon: ""; text: "Log out"; hint: "O"; onClicked: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"]) }
            MenuRow { id: suspend; icon: ""; text: "Suspend"; hint: "S"; onClicked: root.run(["systemctl", "suspend"]) }
            MenuRow { id: reboot; icon: ""; text: "Reboot"; hint: "R"; onClicked: root.run(["systemctl", "reboot"]) }
            MenuRow { id: shutdown; icon: ""; text: "Shut down"; hint: "P"; tint: Theme.red; onClicked: root.run(["systemctl", "poweroff"]) }

            Heading { text: "idle" }
            MenuRow {
                id: awake
                icon: ""
                text: "Keep awake"
                detail: Awake.on ? "ON" : "OFF"
                hint: "A"
                selected: Awake.on
                onClicked: Awake.toggle()
            }
            MenuRow { id: saver; icon: ""; text: "Screensaver now"; hint: "Z"; onClicked: { menu.open = false; Quickshell.execDetached(["qs", "ipc", "call", "screensaver", "start"]); } }

            Heading { visible: root.hasBattery || root.hasTlp; text: "battery" }
            Label {
                visible: root.hasBattery
                Layout.leftMargin: 12
                Layout.bottomMargin: 4
                color: Theme.dimFg
                text: {
                    const pct = Math.round(root.bat.percentage * 100);
                    const t = root.charging ? root.bat.timeToFull : root.bat.timeToEmpty;
                    const bar = "█".repeat(Math.round(pct / 10)) + "░".repeat(10 - Math.round(pct / 10));
                    if (!t) return `${bar} ${pct}%  ${root.charging ? "charging" : "on battery"}`;
                    const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
                    return `${bar} ${pct}%  ${h}h${m}m ${root.charging ? "to full" : "left"}`;
                }
            }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Performance"; detail: "NVIDIA"; selected: root.profile === "performance"; onClicked: root.setProfile("performance", "nvidia") }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Balanced"; detail: "NVIDIA"; selected: root.profile === "balanced"; onClicked: root.setProfile("balanced", "nvidia") }
            MenuRow { visible: root.hasTlp; icon: ""; text: "Power saver"; detail: "Radeon"; selected: root.profile === "power-saver"; onClicked: root.setProfile("power-saver", "radeon") }
        }
    }

    property string host: ""
    FileView {
        path: "/etc/hostname"
        onLoaded: root.host = text().trim()
    }
}

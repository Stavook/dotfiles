import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.widgets

// Laptop battery; hidden where there is none. Click switches the TLP profile.
BarButton {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool charging: dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged
    readonly property int pct: Math.round(dev.percentage * 100)
    property string gpuMode: ""

    visible: dev.isLaptopBattery && dev.isPresent
    // Same four steps and colors as the old waybar module.
    icon: charging ? "" : pct > 75 ? "" : pct > 50 ? "" : pct > 25 ? "" : ""
    text: pct + "%"
    tint: dev.state === UPowerDeviceState.Charging ? Theme.accent : Theme.foreground
    active: menu.open
    onClicked: menu.toggle()

    function setProfile(name, gpu, label) {
        Quickshell.execDetached(["sh", "-c",
            `pkexec tlp ${name} && echo ${gpu} > "$HOME/.cache/gpu-mode" && notify-send "Power Profile" "${label}"`]);
        menu.open = false;
    }

    Dropdown {
        id: menu
        anchorItem: root
        ColumnLayout {
            width: 300
            spacing: 2
            Heading { text: "Power profile" }
            Label {
                text: {
                    const t = root.charging ? root.dev.timeToFull : root.dev.timeToEmpty;
                    if (!t) return root.charging ? "Charging" : "On battery";
                    const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
                    return `${h}h ${m}m ${root.charging ? "until full" : "left"}`;
                }
                color: Theme.dimFg
                Layout.bottomMargin: 6
            }
            MenuRow { icon: ""; text: "Performance"; detail: "NVIDIA"; onClicked: root.setProfile("performance", "nvidia", "Performance (NVIDIA GPU)") }
            MenuRow { icon: ""; text: "Balanced"; detail: "NVIDIA"; onClicked: root.setProfile("balanced", "nvidia", "Balanced (NVIDIA GPU)") }
            MenuRow { icon: ""; text: "Power Saver"; detail: "Radeon"; onClicked: root.setProfile("power-saver", "radeon", "Power Saver (Radeon iGPU)") }
        }
    }
}

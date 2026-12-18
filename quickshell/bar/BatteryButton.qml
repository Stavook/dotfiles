import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat.isLaptopBattery && bat.isPresent
    readonly property bool plugged: !UPower.onBattery
    readonly property bool charging: bat.state === UPowerDeviceState.Charging
    readonly property int pct: Math.round(bat.percentage * 100)
    readonly property bool low: pct <= 15 && !plugged
    readonly property string status: charging ? "Charging" : bat.state === UPowerDeviceState.FullyCharged ? "Full" : plugged ? "Plugged in" : "On battery"
    property real wear: -1
    property int cycles: 0

    function duration(t) {
        return t > 0 ? `${Math.floor(t / 3600)}h ${Math.floor(t % 3600 / 60)}m` : "…";
    }

    visible: present
    icon: plugged ? "\ue054" : pct > 75 ? "\ue055" : pct > 50 ? "\ue057" : pct > 25 ? "\ue056" : "\ue053"
    text: pct + "%"
    readonly property color tone: low ? Theme.red : Theme.foreground
    onClicked: menu.toggle()

    Process {
        id: health
        command: ["sh", "-c", `
            for b in /sys/class/power_supply/BAT*; do
                for k in energy charge; do
                    [ -r "$b/$k"_full ] && [ -r "$b/$k"_full_design ] || continue
                    echo "$(cat "$b/$k"_full) $(cat "$b/$k"_full_design) $(cat "$b/cycle_count" 2>/dev/null || echo 0)"
                    exit
                done
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [full, design, count] = text.trim().split(" ").map(Number);
                root.wear = design > 0 ? Math.max(0, Math.round((1 - full / design) * 100)) : -1;
                root.cycles = count || 0;
            }
        }
    }

    Dropdown {
        id: menu
        anchorItem: root
        name: "battery"
        onOpenChanged: if (open) health.running = true

        TextMetrics { id: stepMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "Performance" }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: root.icon
                iconColor: root.tone
                title: root.status
                Label { text: root.pct + "%"; color: root.tone; font.pixelSize: Theme.titleSize; font.bold: true }
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                Stat {
                    key: root.charging ? "full" : "left"
                    value: root.charging ? root.duration(root.bat.timeToFull) : root.plugged ? "n/a" : root.duration(root.bat.timeToEmpty)
                }
                Stat { key: "rate"; value: Math.abs(root.bat.changeRate).toFixed(1) + " W" }
                Stat { key: "now"; value: root.bat.energy.toFixed(1) + " Wh" }
                Stat { key: "max"; value: root.bat.energyCapacity.toFixed(1) + " Wh" }
                Stat { key: "wear"; value: root.wear >= 0 ? root.wear + "%" : "n/a" }
                Stat { key: "cyc"; value: root.cycles > 0 ? root.cycles : "n/a" }
            }
            Separator { visible: TlpProfile.available; Layout.topMargin: 6 }
            SettingRow {
                visible: TlpProfile.available
                icon: "\ue1bf"
                text: "Profile"
                options: TlpProfile.labels
                current: TlpProfile.index
                value: TlpProfile.index >= 0 ? TlpProfile.labels[TlpProfile.index] : ""
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => TlpProfile.set(i)
            }
        }
    }
}

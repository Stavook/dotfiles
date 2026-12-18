import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: bat.isLaptopBattery && bat.isPresent
    readonly property bool charging: bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged
    readonly property int pct: Math.round(bat.percentage * 100)
    readonly property bool low: pct <= 15 && !charging
    readonly property string batteryIcon: charging ? "" : pct > 75 ? "" : pct > 50 ? "" : pct > 25 ? "" : ""
    readonly property string batteryTime: {
        const t = charging ? bat.timeToFull : bat.timeToEmpty;
        if (!t) return "";
        const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
        return `${h}h ${m}m`;
    }

    icon: ""
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "system"

        TextMetrics { id: stepMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "Performance" }
        TextMetrics { id: pctMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "100%" }
        TextMetrics { id: timeMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "10h 59m" }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            SettingRow {
                visible: KeyboardLayout.layouts.length > 1
                icon: ""
                text: "Layout"
                options: KeyboardLayout.layouts
                current: KeyboardLayout.index
                value: KeyboardLayout.label
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => KeyboardLayout.select(i)
            }
            SettingRow {
                visible: root.hasBattery
                navigable: false
                icon: root.batteryIcon
                tint: root.low ? Theme.red : root.charging ? Theme.accent : Theme.foreground
                value: root.pct + "%"
                detail: root.batteryTime
                valueWidth: pctMetrics.advanceWidth
                detailWidth: timeMetrics.advanceWidth
                Slider {
                    value: root.pct / 100
                    cells: 10
                    navigable: false
                    interactive: false
                    implicitHeight: 14
                    fill: root.low ? Theme.red : Theme.accent
                }
            }
            SettingRow {
                visible: TlpProfile.available
                icon: ""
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

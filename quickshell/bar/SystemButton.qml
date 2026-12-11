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
    readonly property string brightnessIcon: Brightness.percent > 66 ? "" : Brightness.percent > 33 ? "" : ""
    readonly property string batteryTime: {
        const t = charging ? bat.timeToFull : bat.timeToEmpty;
        if (!t) return "";
        const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
        return `${h}h ${m}m`;
    }

    icon: ""
    onClicked: menu.toggle()
    onScrolled: s => { if (Brightness.available) Brightness.change(-s) }

    Dropdown {
        id: menu
        anchorItem: root
        name: "system"
        onOpenChanged: if (open) DisplayScale.refresh()

        TextMetrics { id: stepMetrics; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: "Performance" }
        TextMetrics { id: pctMetrics; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: "100%" }
        TextMetrics { id: timeMetrics; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: "10h 59m" }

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
                icon: ""
                text: "Scale"
                options: DisplayScale.labels
                current: DisplayScale.index
                value: DisplayScale.labels[DisplayScale.index]
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => DisplayScale.set(i)
            }
            SettingRow {
                id: brightRow
                visible: Brightness.available
                icon: root.brightnessIcon
                value: Brightness.percent + "%"
                valueWidth: pctMetrics.advanceWidth
                detailWidth: timeMetrics.advanceWidth
                onAdjusted: d => Brightness.set(Brightness.percent / 100 + d * 0.05)
                Slider {
                    value: Brightness.percent / 100
                    cells: 10
                    navigable: false
                    implicitHeight: 14
                    fill: brightRow.lit ? Theme.background : Theme.accent
                    track: brightRow.lit ? Theme.alpha(Theme.background, 0.3) : Theme.alpha(Theme.foreground, 0.12)
                    onMoved: v => Brightness.set(v)
                }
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

            Separator {}
            NetworkList { scanning: menu.open }
        }
    }
}

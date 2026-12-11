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
        if (!t) return charging ? "charging" : "";
        const h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
        return `${h}h ${m}m ${charging ? "to full" : "left"}`;
    }

    icon: ""
    onClicked: menu.toggle()
    onScrolled: s => { if (Brightness.available) Brightness.change(-s) }

    Dropdown {
        id: menu
        anchorItem: root
        name: "system"
        onOpenChanged: if (open) DisplayScale.refresh()

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            SettingRow {
                id: brightRow
                visible: Brightness.available
                icon: root.brightnessIcon
                text: "Brightness"
                value: Brightness.percent + "%"
                step: d => Brightness.set(Brightness.percent / 100 + d * 0.05)
                Slider {
                    value: Brightness.percent / 100
                    cells: 10
                    navigable: false
                    implicitWidth: 110
                    implicitHeight: 14
                    Layout.fillWidth: false
                    fill: brightRow.lit ? Theme.background : Theme.accent
                    track: brightRow.lit ? Theme.alpha(Theme.background, 0.3) : Theme.alpha(Theme.foreground, 0.12)
                    onMoved: v => Brightness.set(v)
                }
            }
            SettingRow {
                visible: root.hasBattery
                navigable: false
                icon: root.batteryIcon
                text: "Battery"
                tint: root.low ? Theme.red : Theme.foreground
                value: root.pct + "%" + (root.batteryTime ? "  " + root.batteryTime : "")
            }
            SettingRow {
                visible: KeyboardLayout.layouts.length > 1
                icon: ""
                text: "Layout"
                stepper: true
                value: KeyboardLayout.label
                step: d => KeyboardLayout.select((KeyboardLayout.index + d + KeyboardLayout.layouts.length) % KeyboardLayout.layouts.length)
            }
            SettingRow {
                icon: ""
                text: "Scale"
                stepper: true
                value: DisplayScale.labels[DisplayScale.index]
                step: d => DisplayScale.set(Math.max(0, Math.min(DisplayScale.presets.length - 1, DisplayScale.index + d)))
            }

            Separator {}
            NetworkList { scanning: menu.open }
        }
    }
}

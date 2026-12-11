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
    readonly property string batteryIcon: charging ? "" : pct > 75 ? "" : pct > 50 ? "" : pct > 25 ? "" : ""
    readonly property string brightnessIcon: Brightness.percent > 66 ? "" : Brightness.percent > 33 ? "" : ""

    icon: hasBattery ? batteryIcon : ""
    text: hasBattery ? pct + "%" : ""
    tint: hasBattery && bat.state === UPowerDeviceState.Charging ? Theme.accent
        : hasBattery && pct <= 15 ? Theme.red : Theme.foreground
    onClicked: menu.toggle()
    onScrolled: s => { if (Brightness.available) Brightness.change(-s) }

    Dropdown {
        id: menu
        anchorItem: root
        name: "system"
        onOpenChanged: if (open) DisplayScale.refresh()

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 6

            RowLayout {
                visible: Brightness.available
                Layout.fillWidth: true
                spacing: 10
                Icon { text: root.brightnessIcon; size: Theme.barFontSize; Layout.preferredWidth: 28 }
                Slider {
                    value: Brightness.percent / 100
                    onMoved: v => Brightness.set(v)
                }
                Label { text: Brightness.percent + "%"; color: Theme.dimFg; Layout.preferredWidth: 54 }
            }

            RowLayout {
                visible: root.hasBattery
                Layout.fillWidth: true
                spacing: 10
                Icon {
                    text: root.batteryIcon
                    size: Theme.barFontSize
                    color: root.charging ? Theme.accent : Theme.foreground
                    Layout.preferredWidth: 28
                }
                Slider {
                    value: root.pct / 100
                    interactive: false
                    navigable: false
                    fill: root.pct <= 15 && !root.charging ? Theme.red : Theme.accent
                }
                Label { text: root.pct + "%"; color: Theme.dimFg; Layout.preferredWidth: 54 }
            }

            Separator { visible: Brightness.available || root.hasBattery }

            RowLayout {
                visible: KeyboardLayout.layouts.length > 1
                Layout.fillWidth: true
                spacing: 10
                Icon { text: ""; size: Theme.barFontSize; Layout.preferredWidth: 28 }
                Choice {
                    options: KeyboardLayout.layouts
                    current: KeyboardLayout.index
                    onPicked: i => KeyboardLayout.select(i)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Icon { text: ""; size: Theme.barFontSize; Layout.preferredWidth: 28 }
                Choice {
                    options: DisplayScale.labels
                    current: DisplayScale.index
                    onPicked: i => DisplayScale.set(i)
                }
            }

            Separator {}

            NetworkList { scanning: menu.open }
        }
    }
}

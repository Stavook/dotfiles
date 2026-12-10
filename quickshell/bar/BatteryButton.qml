import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool charging: dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged
    readonly property int pct: Math.round(dev.percentage * 100)

    visible: dev.isLaptopBattery && dev.isPresent
    icon: charging ? "" : pct > 75 ? "" : pct > 50 ? "" : pct > 25 ? "" : ""
    text: pct + "%"
    tint: dev.state === UPowerDeviceState.Charging ? Theme.accent : Theme.foreground
    onClicked: Menus.toggle("power")
}

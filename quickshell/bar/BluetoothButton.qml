import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var connected: adapter ? adapter.devices.values.filter(d => d.connected) : []

    visible: adapter !== null
    icon: !on ? "\ue1b9" : connected.length > 0 ? "\ue1b8" : "\ue05c"
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "bluetooth"

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: root.icon
                title: !root.on ? "off" : root.connected.length > 1 ? root.connected.length + " devices"
                    : root.connected.length === 1 ? root.connected[0].name : "not connected"
                Toggle { checked: root.on; onToggled: c => root.adapter.enabled = c }
            }
            Separator { visible: root.on; Layout.topMargin: 10 }
            BluetoothList { visible: root.on; active: menu.open && root.on; adapter: root.adapter }
        }
    }
}

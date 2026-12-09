import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.services
import qs.widgets

// Connection status; click for a Wi-Fi list.
BarButton {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var activeWifi: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null

    icon: wired ? ""
        : activeWifi ? ""
        : ""
    tint: wired || activeWifi ? Theme.foreground : Theme.red
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "network"
        title: "network"
        onOpenChanged: if (root.wifi) root.wifi.scannerEnabled = open

        ColumnLayout {
            width: 320
            spacing: 2
            Heading { text: "wired"; visible: root.wired !== null }

            MenuRow {
                visible: root.wired !== null
                icon: ""
                text: root.wired?.name ?? ""
                detail: "Wired"
                selected: true
            }

            RowLayout {
                visible: root.wifi !== null
                Layout.fillWidth: true
                Layout.topMargin: 6
                Heading { text: "wi-fi" }
                BarButton {
                    inMenu: true
                    icon: Networking.wifiEnabled ? "" : ""
                    active: Networking.wifiEnabled
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            Repeater {
                model: root.wifi && Networking.wifiEnabled
                    ? root.wifi.networks.values.slice().sort((a, b) => b.signalStrength - a.signalStrength).slice(0, 10)
                    : []
                delegate: ColumnLayout {
                    id: net
                    required property var modelData
                    property bool asking: false
                    Layout.fillWidth: true
                    spacing: 4
                    MenuRow {
                        icon: net.modelData.signalStrength > 0.66 ? "" : net.modelData.signalStrength > 0.33 ? "" : ""
                        text: net.modelData.name
                        detail: net.modelData.connected ? "Connected"
                            : net.modelData.security === WifiSecurityType.Open ? "Open" : ""
                        selected: net.modelData.connected
                        onClicked: {
                            if (net.modelData.connected) net.modelData.disconnect();
                            else if (net.modelData.known || net.modelData.security === WifiSecurityType.Open) net.modelData.connect();
                            else net.asking = !net.asking;
                        }
                    }
                    TextField {
                        visible: net.asking
                        placeholder: "Password"
                        echo: TextInput.Password
                        onAccepted: t => { net.modelData.connectWithPsk(t); net.asking = false; }
                    }
                }
            }
        }
    }
}

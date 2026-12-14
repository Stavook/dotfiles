import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool showWifi: wifiDevice !== null && !wired && netOn
    readonly property var wifiNet: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
    readonly property string connection: wired ? wired.name : wifiNet ? wifiNet.name : NetStats.iface

    readonly property bool online: [NetworkConnectivity.Full, NetworkConnectivity.Unknown].includes(Networking.connectivity)

    property bool wiredKind: !devices.some(d => d.type === DeviceType.Wifi)
    onWiredChanged: if (wired) wiredKind = true
    onWifiChanged: if (wifi && !wired) wiredKind = false

    icon: !wired && !wifi ? (wiredKind ? "" : "") : !online ? "" : wired ? "" : ""
    onClicked: menu.toggle()

    property bool netOn: true
    function setEnabled(on) {
        if (on === netOn) return;
        netOn = on;
        Quickshell.execDetached(["nmcli", "networking", on ? "on" : "off"]);
        if (on && wifiDevice) Networking.wifiEnabled = true;
    }

    Process {
        id: stateProc
        command: ["nmcli", "-t", "-f", "NETWORKING", "general"]
        stdout: StdioCollector { onStreamFinished: root.netOn = text.trim() === "enabled" }
    }

    Dropdown {
        id: menu
        anchorItem: root
        name: "network"
        onOpenChanged: {
            if (open) { NetStats.acquire(); stateProc.running = true; }
            else NetStats.release();
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 0
                Icon { text: root.wiredKind ? "" : root.wifi ? "" : ""; size: Theme.titleSize; Layout.leftMargin: 10; Layout.preferredWidth: 20 }
                Title { Layout.leftMargin: 8; text: !root.netOn ? "off" : root.connection !== "" ? root.connection : "offline" }
                Toggle { checked: root.netOn; onToggled: c => root.setEnabled(c); Layout.rightMargin: 12 }
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                Stat { key: "down"; value: NetStats.rate(NetStats.down) }
                Stat { key: "up"; value: NetStats.rate(NetStats.up) }
                Stat { key: "rx"; value: NetStats.size(NetStats.received) }
                Stat { key: "tx"; value: NetStats.size(NetStats.sent) }
                Stat {
                    key: "ping"
                    value: NetStats.ping >= 0 ? (NetStats.ping < 10 ? NetStats.ping.toFixed(1) : Math.round(NetStats.ping)) + " ms"
                        : NetStats.ping === -1 ? "timeout" : "…"
                }
                Stat { key: "loss"; value: NetStats.loss < 0 ? "…" : Math.round(NetStats.loss * 100) + "%" }
                Stat { key: "ip"; value: NetStats.ip || "none" }
                Stat { key: "dns"; value: NetStats.dns[0] ?? "none" }
            }
            Separator { visible: root.showWifi; Layout.topMargin: 6 }
            WifiList { visible: root.showWifi; active: menu.open && root.showWifi; device: root.wifiDevice }
        }
    }
}

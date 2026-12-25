import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var mon: Hyprland.monitorFor(root.QsWindow.window?.screen ?? null)?.lastIpcObject ?? ({})
    readonly property real mmWidth: mon.physicalWidth ?? 0
    readonly property real mmHeight: mon.physicalHeight ?? 0
    readonly property string inches: mmWidth > 0 ? (Math.hypot(mmWidth, mmHeight) / 25.4).toFixed(1) + "\"" : "unknown"
    readonly property string dpi: mmWidth > 0 ? Math.round(mon.width / (mmWidth / 25.4)) : "unknown"

    icon: "\ue11d"
    onClicked: menu.toggle()
    onScrolled: s => { if (Brightness.available) Brightness.change(-s) }

    Dropdown {
        id: menu
        anchorItem: root
        name: "display"
        onOpenChanged: if (open) { DisplayRate.refresh(); DisplayScale.refresh(); }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue11d"
                title: root.mon.model || root.mon.name || "display"
            }
            Separator { Layout.topMargin: 10 }
            Meter {
                visible: Brightness.available
                key: "brt"
                value: Brightness.percent + "%"
                level: Brightness.percent / 100
                onMoved: v => Brightness.set(v)
                onAdjusted: d => Brightness.set(Brightness.percent / 100 + d * 0.05)
            }
            Separator { visible: Brightness.available; Layout.topMargin: 6 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatStep {
                    key: "rate"
                    value: DisplayRate.labels[DisplayRate.index] ?? "…"
                    options: DisplayRate.labels
                    current: DisplayRate.index
                    onPicked: i => DisplayRate.set(i)
                }
                StatStep {
                    key: "zoom"
                    value: DisplayScale.labels[DisplayScale.index]
                    options: DisplayScale.labels
                    current: DisplayScale.index
                    onPicked: i => DisplayScale.set(i)
                }
                Stat { key: "res"; value: root.mon.width ? root.mon.width + "x" + root.mon.height : "…" }
                Stat { key: "port"; value: root.mon.name ?? "…" }
                Stat { key: "size"; value: root.inches }
                Stat { key: "dpi"; value: root.dpi }
                Stat { key: "vrr"; value: root.mon.vrr ? "on" : "off" }
                Stat { key: "hdr"; value: (root.mon.colorManagementPreset ?? "").startsWith("hdr") ? "on" : "off" }
            }
        }
    }
}

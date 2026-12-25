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
    readonly property var levels: Array.from({ length: 20 }, (_, i) => (i + 1) * 5)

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
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatStep {
                    visible: Brightness.available
                    Layout.columnSpan: 2
                    key: "brt"
                    value: Brightness.percent + "%"
                    options: root.levels
                    current: Math.max(0, Math.round(Brightness.percent / 5) - 1)
                    onPicked: i => Brightness.set(root.levels[i] / 100)
                }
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

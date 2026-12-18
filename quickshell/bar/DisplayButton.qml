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

    Dropdown {
        id: menu
        anchorItem: root
        name: "display"
        onOpenChanged: if (open) { DisplayRate.refresh(); DisplayScale.refresh(); }

        TextMetrics { id: stepMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "Performance" }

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
                Stat { key: "res"; value: root.mon.width ? root.mon.width + "x" + root.mon.height : "…" }
                Stat { key: "port"; value: root.mon.name ?? "…" }
                Stat { key: "size"; value: root.inches }
                Stat { key: "dpi"; value: root.dpi }
                Stat { key: "vrr"; value: root.mon.vrr ? "on" : "off" }
                Stat { key: "hdr"; value: (root.mon.colorManagementPreset ?? "").startsWith("hdr") ? "on" : "off" }
            }
            Separator { Layout.topMargin: 6 }
            SettingRow {
                icon: "\ue038"
                text: "Rate"
                options: DisplayRate.labels
                current: DisplayRate.index
                value: DisplayRate.labels[DisplayRate.index] ?? ""
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => DisplayRate.set(i)
            }
            SettingRow {
                icon: "\ue2ec"
                text: "Scale"
                options: DisplayScale.labels
                current: DisplayScale.index
                value: DisplayScale.labels[DisplayScale.index]
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => DisplayScale.set(i)
            }
        }
    }
}

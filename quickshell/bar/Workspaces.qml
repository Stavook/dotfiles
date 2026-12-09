import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.widgets

// Workspace numbers on this monitor, styled like the old waybar: the active
// one in the accent color, hover fills orange. The first number sits 20px
// from the screen edge (10 + 2 margin + 8 padding).
Item {
    id: root
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var list: Hyprland.workspaces.values
        .filter(w => w.id > 0 && w.monitor === monitor)
        .sort((a, b) => a.id - b.id)

    implicitWidth: row.implicitWidth + 20
    implicitHeight: Theme.barHeight

    Row {
        id: row
        x: 10
        height: parent.height
        leftPadding: 2
        rightPadding: 2
        spacing: 4
        Repeater {
            model: root.list
            delegate: Item {
                required property var modelData
                readonly property var ws: modelData
                readonly property bool active: ws === root.monitor?.activeWorkspace
                width: num.implicitWidth + 16
                height: row.height
                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    color: ma.containsMouse ? Theme.orange : "transparent"
                }
                Label {
                    id: num
                    anchors.centerIn: parent
                    text: parent.ws.id
                    font.pixelSize: Theme.barFontSize
                    color: ma.containsMouse ? Theme.background
                         : parent.active ? Theme.accent : Theme.foreground
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: parent.ws.activate()
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${e.angleDelta.y > 0 ? "e-1" : "e+1"}" })`)
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.widgets

// Workspace numbers on this monitor. A pill slides to the active one.
Item {
    id: root
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var list: Hyprland.workspaces.values
        .filter(w => w.id > 0 && w.monitor === monitor)
        .sort((a, b) => a.id - b.id)

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barHeight - 12

    Rectangle {
        id: pill
        readonly property Item target: {
            for (let i = 0; i < rep.count; i++) {
                const it = rep.itemAt(i);
                if (it && it.ws === root.monitor?.activeWorkspace) return it;
            }
            return null;
        }
        visible: target !== null
        x: target ? target.x : 0
        width: target ? target.width : 0
        height: parent.height
        radius: height / 2
        color: Theme.alpha(Theme.accent, 0.25)
        Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
    }

    Row {
        id: row
        height: parent.height
        Repeater {
            id: rep
            model: root.list
            delegate: Item {
                required property var modelData
                readonly property var ws: modelData
                readonly property bool active: ws === root.monitor?.activeWorkspace
                width: Math.max(28, num.implicitWidth + 16)
                height: row.height
                Label {
                    id: num
                    anchors.centerIn: parent
                    text: parent.ws.id
                    color: parent.ws.urgent ? Theme.red : parent.active ? Theme.accent : Theme.foreground
                    font.bold: parent.active
                }
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: ma.containsMouse && !parent.active ? Theme.alpha(Theme.foreground, 0.10) : "transparent"
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.ws.activate()
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${e.angleDelta.y > 0 ? "e-1" : "e+1"}" })`)
    }
}

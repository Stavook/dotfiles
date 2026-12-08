import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + 4
    exclusiveZone: Theme.barHeight
    color: "transparent"

    Item {
        anchors.fill: parent
        anchors.topMargin: 4
        anchors.leftMargin: 6
        anchors.rightMargin: 6

        Island {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            Workspaces { screen: bar.screen }
            WindowTitle { screen: bar.screen }
        }

        Island {
            anchors.centerIn: parent
            Clock {}
        }

        RowLayout {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Media {}
            Utilities { barWindow: bar }
            Island {
                BatteryButton {}
                AudioButton {}
                MicButton {}
                PowerButton {}
            }
        }
    }
}

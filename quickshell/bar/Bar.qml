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
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: Theme.background

    IdleInhibitor {
        window: bar
        enabled: Awake.on
    }

    Item {
        anchors.fill: parent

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
            spacing: 0
            Media {}
            Utilities { barWindow: bar }
            Island {
                WeatherButton {}
                NetworkButton {}
                BluetoothButton {}
                AudioButton {}
                DisplayButton {}
                BatteryButton {}
                MouseButton {}
                KeyboardButton {}
                PowerButton {}
            }
        }
    }
}

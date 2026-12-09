import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Drawer: only the chevron shows until clicked, then the rest slides out.
Island {
    id: root
    required property var barWindow
    property bool open: false

    BarButton {
        icon: root.open ? "" : ""
        tint: root.open ? Theme.orange : Theme.accent
        onClicked: root.open = !root.open
    }

    Item {
        id: drawer
        clip: true
        implicitHeight: Theme.barHeight
        implicitWidth: root.open ? items.implicitWidth : 0
        opacity: root.open ? 1 : 0
        Behavior on implicitWidth { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 300 } }

        RowLayout {
            id: items
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Tray { barWindow: root.barWindow }
            BarButton {
                visible: KeyboardLayout.label !== ""
                text: KeyboardLayout.label
                onClicked: KeyboardLayout.next()
            }
            NetworkButton {}
            BarButton {
                visible: Brightness.available
                icon: Brightness.percent > 66 ? "" : Brightness.percent > 33 ? "" : ""
                text: Brightness.percent + "%"
                onScrolled: s => Brightness.change(-s)
            }
            NotificationButton {}
            ShareButton {}
            WeatherButton {}
        }
    }
}

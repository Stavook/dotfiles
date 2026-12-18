import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: Notifs.dnd ? "" : ""
    text: Notifs.history.length > 0 ? Notifs.history.length : ""
    tint: Notifs.dnd ? Theme.orange : Theme.foreground
    onClicked: m => {
        if (m.button === Qt.RightButton) Notifs.dnd = !Notifs.dnd;
        else center.toggle();
    }

    Dropdown {
        id: center
        anchorItem: root
        name: "notifications"
        onOpenChanged: if (!open) Notifs.markRead()

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: Notifs.dnd ? "\ue05a" : "\ue059"
                title: "Notifications"
                RowLayout {
                    layoutDirection: Qt.RightToLeft
                    spacing: 8
                    Toggle { checked: !Notifs.dnd; onToggled: c => Notifs.dnd = !c }
                    BarButton {
                        visible: Notifs.history.length > 0
                        inMenu: true
                        implicitHeight: 26
                        icon: "\ue18e"
                        onClicked: Notifs.clear()
                    }
                }
            }
            Separator { Layout.topMargin: 10 }

            Label {
                visible: Notifs.history.length === 0
                text: "Nothing here"
                color: Theme.muted
                font.pixelSize: Theme.textSize
                Layout.alignment: Qt.AlignHCenter
                Layout.margins: 20
            }

            Flickable {
                visible: Notifs.history.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.preferredHeight: Math.min(list.implicitHeight, 460)
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: list
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: Notifs.history
                        delegate: NotificationCard {
                            required property var modelData
                            Layout.fillWidth: true
                            entry: modelData
                            onClose: Notifs.remove(modelData.id)
                        }
                    }
                }
            }
        }
    }
}

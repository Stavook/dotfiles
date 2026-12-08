import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Bell with an unread count. Click opens the history; right click toggles
// do-not-disturb.
BarButton {
    id: root
    icon: Notifs.dnd ? "" : ""
    text: Notifs.unread > 0 ? Notifs.unread : ""
    tint: Notifs.unread > 0 ? Theme.accent : Theme.foreground
    active: center.open
    onClicked: m => {
        if (m.button === Qt.RightButton) Notifs.dnd = !Notifs.dnd;
        else center.toggle();
    }

    Dropdown {
        id: center
        anchorItem: root
        onOpenChanged: if (!open) Notifs.markRead()

        ColumnLayout {
            width: 380
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Heading { text: "Notifications"; Layout.fillWidth: true }
                BarButton {
                    icon: Notifs.dnd ? "" : ""
                    text: Notifs.dnd ? "Silent" : "On"
                    active: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                BarButton { icon: ""; onClicked: Notifs.clear() }
            }

            Label {
                visible: Notifs.history.length === 0
                text: "Nothing here"
                color: Theme.muted
                Layout.alignment: Qt.AlignHCenter
                Layout.margins: 20
            }

            Flickable {
                visible: Notifs.history.length > 0
                Layout.fillWidth: true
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

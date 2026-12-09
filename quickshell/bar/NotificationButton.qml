import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Bell with the number of saved notifications. Click opens the list, right
// click toggles do-not-disturb (orange while on).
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
        title: "notifications"
        badge: Notifs.history.length + " saved"
        onOpenChanged: if (!open) Notifs.markRead()

        ColumnLayout {
            width: 380
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Heading { text: "history" }
                BarButton {
                    inMenu: true
                    icon: Notifs.dnd ? "" : ""
                    text: Notifs.dnd ? "Silent" : "On"
                    active: Notifs.dnd
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                BarButton { inMenu: true; icon: ""; onClicked: Notifs.clear() }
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

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: Notifs.unread > 0 ? "\ue42b" : Notifs.dnd ? "\ue05a" : "\ue059"
    onClicked: m => {
        if (m.button === Qt.RightButton) Notifs.dnd = !Notifs.dnd;
        else center.toggle();
    }

    property real now: Date.now()
    property real expandedId: -1
    readonly property var groups: {
        const out = [];
        for (const n of Notifs.history) {
            const app = n.app || "Other";
            const found = out.find(g => g.app === app);
            if (found) found.items.push(n);
            else out.push({ app: app, items: [n] });
        }
        return out;
    }

    Dropdown {
        id: center
        anchorItem: root
        name: "notifications"
        onOpenChanged: {
            root.now = Date.now();
            root.expandedId = -1;
            Notifs.markRead();
        }
        keyHandler: e => {
            if (e.key !== Qt.Key_Backspace) return false;
            const it = center.rows()[center.cursor];
            if (!center.showCursor || !it || !it.remove) return false;
            it.remove();
            return true;
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: Notifs.dnd ? "\ue05a" : "\ue059"
                title: Notifs.history.length > 0 ? "Notifications" : "No notifications"
                Toggle { checked: !Notifs.dnd; onToggled: c => Notifs.dnd = !c }
            }
            Separator { visible: view.visible; Layout.topMargin: 10 }

            Flickable {
                id: view
                visible: Notifs.history.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(list.implicitHeight, 460)
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                function reveal(item) {
                    const y = item.mapToItem(list, 0, 0).y;
                    if (y < contentY) contentY = y;
                    else if (y + item.height > contentY + height) contentY = y + item.height - height;
                }

                ColumnLayout {
                    id: list
                    width: parent.width
                    spacing: 0
                    Repeater {
                        model: root.groups
                        delegate: ColumnLayout {
                            id: group
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 0
                            Separator { visible: group.index > 0 }
                            Repeater {
                                model: group.modelData.items
                                delegate: NotificationCard {
                                    id: card
                                    required property var modelData
                                    required property int index
                                    entry: modelData
                                    tag: index === 0 ? group.modelData.app : ""
                                    now: root.now
                                    expanded: root.expandedId === modelData.id
                                    onToggled: root.expandedId = expanded ? -1 : modelData.id
                                    onFocused: view.reveal(card)
                                    onClose: {
                                        Qt.callLater(center.focusCursor);
                                        Notifs.remove(modelData.id);
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Separator { visible: view.visible }
            StatAction { visible: view.visible; text: "Clear all"; onClicked: Notifs.clear() }
        }
    }
}

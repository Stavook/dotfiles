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
            if (!open) Notifs.markRead();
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
                Layout.leftMargin: 10
                Layout.preferredHeight: 34
            }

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
                            Layout.fillWidth: true
                            spacing: 0
                            Label {
                                text: group.modelData.app.toUpperCase()
                                color: Theme.muted
                                font.pixelSize: Theme.labelSize
                                font.letterSpacing: 1
                                Layout.fillWidth: true
                                Layout.leftMargin: 10
                                Layout.rightMargin: 10
                                Layout.preferredHeight: 34
                            }
                            Repeater {
                                model: group.modelData.items
                                delegate: NotificationCard {
                                    id: card
                                    required property var modelData
                                    entry: modelData
                                    now: root.now
                                    expanded: root.expandedId === modelData.id
                                    onToggled: root.expandedId = expanded ? -1 : modelData.id
                                    onFocused: view.reveal(card)
                                    onClose: {
                                        Notifs.remove(modelData.id);
                                        Qt.callLater(center.focusCursor);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

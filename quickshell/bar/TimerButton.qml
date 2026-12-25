import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: ""
    text: Timers.next ? Timers.format(Timers.left(Timers.next)) : ""
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "timer"
        onOpenChanged: {
            Timers.now = Date.now();
            Timers.stopAlarm();
            Notifs.dismissApp("Timer");
            if (open) Qt.callLater(() => menu.showCursor = true);
        }
        keyHandler: e => {
            if (e.key !== Qt.Key_Backspace) return false;
            const it = menu.rows()[menu.cursor];
            if (!it || !it.remove) return false;
            it.remove();
            return true;
        }

        TextMetrics { id: timeMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: Timers.running.some(t => (t.total ?? t.duration) >= 3600000) ? "0:00:00" : "00:00" }

        component TimerRow: Meter {
            required property var modelData
            readonly property var t: modelData
            key: Timers.nameOf(t)
            value: !t.done ? Timers.format(Timers.left(t)) : t.label !== "" ? Timers.short(Math.round(t.duration / 1000)) : ""
            valueWidth: timeMetrics.advanceWidth
            level: Timers.left(t) / (t.total ?? t.duration)
            dim: t.done || t.paused
            bar: !t.done
            interactive: false
            onActivated: {
                Qt.callLater(menu.focusCursor);
                Timers.toggle(t.id);
            }
            onAdjusted: d => {
                Qt.callLater(menu.focusCursor);
                Timers.extend(t.id, d * 60000);
            }
            onRemoved: {
                Qt.callLater(menu.focusCursor);
                Timers.remove(t.id);
            }
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue1e0"
                title: Timers.next ? Timers.nameOf(Timers.next) : "Timers"
                Label {
                    visible: Timers.next !== null
                    text: Timers.next ? Timers.format(Timers.left(Timers.next)) : ""
                    font.pixelSize: Theme.titleSize
                    font.bold: true
                }
            }
            Separator { Layout.topMargin: 10 }
            StatField {
                id: entry
                key: "new"
                keyWidth: 86
                implicitHeight: 34
                placeholder: "5m, 1h30, 90s tea"
                onAccepted: t => {
                    if (!Timers.addText(t)) entry.text = t;
                }
            }
            Repeater { model: Timers.running; delegate: TimerRow {} }
            Separator { visible: Timers.finished.length > 0; Layout.topMargin: 6 }
            Repeater { model: Timers.finished; delegate: TimerRow {} }
        }
    }
}

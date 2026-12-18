import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: ""
    text: Timers.next ? Timers.format(Timers.left(Timers.next)) : ""
    tint: Timers.anyDone ? Theme.red : Timers.next ? Theme.accent : Theme.foreground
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

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            TextField {
                id: entry
                placeholder: "5m, 1h30, 90s tea"
                onAccepted: t => {
                    if (!Timers.addText(t)) entry.text = t;
                }
            }

            Separator { visible: Timers.timers.length > 0; Layout.topMargin: 10 }

            Repeater {
                model: Timers.timers
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property var t: modelData
                    property bool navigable: true
                    property bool kbFocus: false
                    readonly property bool lit: kbFocus || rowMouse.containsMouse
                    readonly property color tint: t.done ? Theme.red : t.paused ? Theme.muted : Theme.foreground
                    readonly property real progress: t.duration > 0 ? 1 - Timers.left(t) / t.duration : 1
                    function activate() { Timers.toggle(t.id) }
                    function remove() {
                        Timers.remove(t.id);
                        Qt.callLater(menu.focusCursor);
                    }

                    Layout.fillWidth: true
                    implicitHeight: 34
                    color: lit ? Theme.alpha(tint, 0.9) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        Label {
                            text: row.t.label !== "" ? row.t.label : Timers.short(Math.round(row.t.duration / 1000))
                            color: row.lit ? Theme.background : row.tint
                            font.pixelSize: Theme.textSize
                            Layout.preferredWidth: 90
                        }
                        Slider {
                            navigable: false
                            interactive: false
                            implicitHeight: 14
                            value: 1 - row.progress
                            fill: row.lit ? Theme.background : row.t.paused ? Theme.muted : Theme.accent
                            track: row.lit ? Theme.alpha(Theme.background, 0.25) : row.t.done ? Theme.alpha(Theme.red, 0.25) : Theme.alpha(Theme.foreground, 0.12)
                        }
                        Label {
                            text: row.t.done ? "done" : Timers.format(Timers.left(row.t))
                            color: row.lit ? Theme.background : row.tint
                            font.pixelSize: Theme.textSize
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: 64
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => m.button === Qt.RightButton ? row.remove() : row.activate()
                    }
                }
            }
        }
    }
}

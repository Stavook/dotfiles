import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: Timers.anyDone ? "" : ""
    text: Timers.next ? Timers.format(Timers.left(Timers.next)) : ""
    tint: Timers.anyDone ? Theme.red : Timers.next ? Theme.accent : Timers.allPaused ? Theme.muted : Theme.foreground
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "timer"
        onOpenChanged: if (open) { Timers.now = Date.now(); Timers.stopAlarm(); }

        ColumnLayout {
            width: 380
            spacing: 2

            TextField {
                id: entry
                placeholder: "5m, 1h30, 90s tea"
                onAccepted: t => {
                    if (!Timers.addText(t)) entry.text = t;
                }
            }

            Separator { visible: Timers.timers.length > 0 }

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
                    function adjust(step) { Timers.extend(t.id, step * 60) }
                    function remove() { Timers.remove(t.id) }

                    Layout.fillWidth: true
                    implicitHeight: 34
                    color: lit ? Theme.alpha(tint, 0.9) : "transparent"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        height: 2
                        width: parent.width * Math.min(1, Math.max(0, row.progress))
                        color: row.lit ? Theme.background : row.t.done ? Theme.red : Theme.accent
                        visible: !row.t.done
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        Icon {
                            text: row.t.done ? "" : row.t.paused ? "" : ""
                            size: 18
                            color: row.lit ? Theme.background : row.t.done ? Theme.red : row.t.paused ? Theme.muted : Theme.accent
                        }
                        Label {
                            text: row.t.label !== "" ? row.t.label : Timers.short(Math.round(row.t.duration / 1000))
                            color: row.lit ? Theme.background : row.tint
                            Layout.fillWidth: true
                        }
                        Label {
                            text: row.t.done ? "done" : Timers.format(Timers.left(row.t))
                            color: row.lit ? Theme.background : row.tint
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => m.button === Qt.RightButton ? row.remove() : row.activate()
                        onWheel: w => row.adjust(w.angleDelta.y > 0 ? 1 : -1)
                    }
                }
            }
        }
    }
}

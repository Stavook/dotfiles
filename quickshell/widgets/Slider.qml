import QtQuick
import QtQuick.Layouts
import qs.services

// Horizontal 0..1 slider drawn as a row of blocks. Drag, click, scroll, or
// Left/Right when it has the keyboard cursor.
Item {
    id: root
    property real value: 0
    property bool navigable: true
    property bool kbFocus: false
    readonly property int cells: 20
    signal moved(real value)

    Layout.fillWidth: true
    implicitHeight: 20

    function set(v) { root.moved(Math.max(0, Math.min(1, v))) }
    function adjust(step) { set(value + step * 0.05) }
    function activate() {}

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        color: "transparent"
        border.width: root.kbFocus ? 1 : 0
        border.color: Theme.accent
    }

    Row {
        anchors.fill: parent
        spacing: 2
        Repeater {
            model: root.cells
            Rectangle {
                required property int index
                width: (root.width - (root.cells - 1) * 2) / root.cells
                height: root.height
                color: index < Math.round(Math.min(1, root.value) * root.cells)
                    ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => root.set(m.x / width)
        onPositionChanged: m => { if (pressed) root.set(m.x / width) }
        onWheel: w => root.adjust(w.angleDelta.y > 0 ? 1 : -1)
    }
}

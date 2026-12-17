import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property real value: 0
    property bool navigable: true
    property bool kbFocus: false
    property bool interactive: true
    property color fill: Theme.accent
    property color track: Theme.alpha(Theme.foreground, 0.12)
    property int cells: 20
    property var cellColor: null
    property bool scrollable: true
    readonly property int marker: Math.round(Math.max(0, Math.min(1, value)) * (cells - 1))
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
                color: root.cellColor ? root.cellColor(index / (root.cells - 1)) : index < Math.round(Math.min(1, root.value) * root.cells) ? root.fill : root.track
                opacity: !root.cellColor || index === root.marker ? 1 : 0.35
            }
        }
    }

    MouseArea {
        enabled: root.interactive
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => root.set(m.x / width)
        onPositionChanged: m => { if (pressed) root.set(m.x / width) }
        onWheel: w => {
            if (root.scrollable) root.adjust(w.angleDelta.y > 0 ? 1 : -1);
            else w.accepted = false;
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.services

// Horizontal 0..1 slider. Drag, click or scroll.
Item {
    id: root
    property real value: 0
    signal moved(real value)

    Layout.fillWidth: true
    implicitHeight: 22

    function set(v) { root.moved(Math.max(0, Math.min(1, v))) }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.alpha(Theme.foreground, 0.12)
        Rectangle {
            width: Math.min(1, root.value) * parent.width
            height: parent.height
            radius: 3
            color: Theme.accent
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 120 } }
        }
    }
    Rectangle {
        x: Math.min(1, root.value) * (parent.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; radius: 8
        color: Theme.foreground
        border.width: 3
        border.color: Theme.accent
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: m => root.set(m.x / width)
        onPositionChanged: m => { if (pressed) root.set(m.x / width) }
        onWheel: w => root.set(root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))
    }
}

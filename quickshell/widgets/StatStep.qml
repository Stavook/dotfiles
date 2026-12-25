import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root
    property alias key: stat.key
    property alias value: stat.value
    property var options: []
    property int current: -1
    property bool navigable: options.length > 1
    property bool kbFocus: false
    readonly property bool lit: navigable && (kbFocus || mouse.containsMouse)
    signal picked(int index)

    function pick(i) { if (i >= 0 && i < options.length && i !== current) root.picked(i) }
    function adjust(d) { pick(Math.max(0, Math.min(options.length - 1, current + d))) }
    function activate() { pick((current + 1) % options.length) }

    Layout.fillWidth: true
    Layout.preferredWidth: Theme.menuWidth / 2
    implicitHeight: Theme.rowHeight
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    Stat {
        id: stat
        anchors.fill: parent
        keyColor: root.lit ? Theme.background : Theme.muted
        valueColor: root.lit ? Theme.background : root.navigable ? Theme.accent : Theme.foreground
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: root.navigable
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? root.adjust(-1) : root.activate()
        onWheel: w => root.adjust(w.angleDelta.y > 0 ? 1 : -1)
    }
}

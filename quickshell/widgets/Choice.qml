import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property var options: []
    property int current: -1
    property bool navigable: true
    property bool kbFocus: false
    signal picked(int index)

    Layout.fillWidth: true
    implicitHeight: 24

    function adjust(step) {
        if (options.length === 0) return;
        const i = Math.max(0, Math.min(options.length - 1, (current < 0 ? 0 : current) + step));
        if (i !== current) root.picked(i);
    }
    function activate() {
        if (options.length > 0) root.picked((current + 1) % options.length);
    }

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
            model: root.options
            Rectangle {
                id: cell
                required property int index
                required property var modelData
                readonly property bool on: index === root.current
                width: (root.width - (root.options.length - 1) * 2) / root.options.length
                height: root.height
                color: on ? Theme.accent : cellMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.25) : Theme.alpha(Theme.foreground, 0.12)
                Label {
                    anchors.centerIn: parent
                    text: cell.modelData
                    color: cell.on ? Theme.background : Theme.foreground
                    font.pixelSize: Theme.fontSize - 4
                }
                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!cell.on) root.picked(cell.index)
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.services

Flow {
    id: root
    property var colors: []
    property bool navigable: true
    property bool kbFocus: false
    property int current: 0
    signal picked(int index)
    signal removed(int index)
    signal added()

    function adjust(step) { current = Math.max(0, Math.min(colors.length, current + step)) }
    function activate() {
        if (current >= colors.length) added();
        else picked(current);
    }
    function remove() { if (current < colors.length) removed(current) }

    Layout.fillWidth: true
    Layout.margins: 10
    spacing: 8

    Repeater {
        model: root.colors.length + 1
        Rectangle {
            id: swatch
            required property int index
            readonly property bool add: index === root.colors.length
            readonly property bool lit: mouse.containsMouse || root.kbFocus && root.current === index
            width: 25
            height: 25
            color: add ? "transparent" : root.colors[index]
            border.width: lit ? 3 : add ? 1 : 0
            border.color: lit ? Theme.foreground : Theme.muted

            Icon {
                visible: swatch.add
                anchors.centerIn: parent
                text: "\ue13d"
                size: 14
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: m => {
                    root.current = swatch.index;
                    if (m.button === Qt.RightButton) root.remove();
                    else root.activate();
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property string key: ""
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
    implicitHeight: flow.implicitHeight + 8

    Label {
        x: 10
        width: 48
        height: Theme.rowHeight
        text: root.key.toUpperCase()
        color: Theme.muted
        font.pixelSize: Theme.labelSize
        font.letterSpacing: 1
    }

    Flow {
        id: flow
        x: 66
        y: 4
        width: root.width - x - 10
        spacing: 8

        Repeater {
            model: root.colors.length + 1
            Rectangle {
                id: swatch
                required property int index
                readonly property bool add: index === root.colors.length
                readonly property bool lit: mouse.containsMouse || root.kbFocus && root.current === index
                width: 14
                height: 14
                color: add ? "transparent" : root.colors[index]
                border.width: lit ? 2 : add ? 1 : 0
                border.color: lit ? Theme.foreground : Theme.muted

                Icon {
                    visible: swatch.add
                    anchors.centerIn: parent
                    text: "\ue13d"
                    size: 10
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    anchors.margins: -4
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
}

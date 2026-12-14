import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property bool checked: false
    property bool navigable: true
    property bool kbFocus: false
    signal toggled(bool checked)

    function activate() { root.toggled(!checked) }
    function adjust(step) { if ((step > 0) !== checked) root.toggled(step > 0) }

    implicitWidth: 50
    implicitHeight: 26
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        color: "transparent"
        border.width: root.kbFocus || mouse.containsMouse ? 1 : 0
        border.color: Theme.foreground
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: Theme.border
        border.color: root.checked ? Theme.accent : Theme.muted
        Behavior on border.color { ColorAnimation { duration: Theme.anim } }

        Rectangle {
            width: parent.height - 6
            height: width
            y: 3
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? Theme.accent : Theme.muted
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -3
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activate()
    }
}

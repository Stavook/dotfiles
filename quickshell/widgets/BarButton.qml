import QtQuick
import QtQuick.Layouts
import qs.services

// Clickable bar item: an optional icon and text, with a hover highlight.
Item {
    id: btn
    property string icon: ""
    property string text: ""
    property color tint: Theme.foreground
    property bool active: false
    property real iconSize: 17
    signal clicked(var mouse)
    signal scrolled(int step)

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Theme.barHeight - 12
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: btn.active ? Theme.alpha(Theme.accent, 0.22)
             : mouse.containsMouse ? Theme.alpha(Theme.foreground, 0.10) : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            visible: btn.icon !== ""
            text: btn.icon
            size: btn.iconSize
            color: btn.active ? Theme.accent : btn.tint
        }
        Label {
            visible: btn.text !== ""
            text: btn.text
            color: btn.tint
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => btn.clicked(m)
        onWheel: w => btn.scrolled(w.angleDelta.y > 0 ? -1 : 1)
    }
}

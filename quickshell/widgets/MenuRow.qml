import QtQuick
import QtQuick.Layouts
import qs.services

// A full-width row in a dropdown menu: icon, text, optional detail on the right.
Rectangle {
    id: row
    property string icon: ""
    property string text: ""
    property string detail: ""
    property bool selected: false
    property color tint: Theme.foreground
    signal clicked()

    Layout.fillWidth: true
    implicitWidth: content.implicitWidth + 24
    implicitHeight: 38
    radius: 10
    color: selected ? Theme.alpha(Theme.accent, 0.22)
         : ma.containsMouse ? Theme.alpha(Theme.foreground, 0.08) : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12
        Icon { visible: row.icon !== ""; text: row.icon; color: row.selected ? Theme.accent : row.tint }
        Label { text: row.text; color: row.tint; Layout.fillWidth: true }
        Label { visible: row.detail !== ""; text: row.detail; color: Theme.muted; font.pixelSize: Theme.fontSize - 2 }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}

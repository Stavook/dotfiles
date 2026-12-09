import QtQuick
import QtQuick.Layouts
import qs.services

// A full-width row in a menu: icon, text, optional detail and key hint on the
// right. `selected` marks the current choice (accent bar on the left); the
// keyboard cursor or the mouse inverts the row.
Rectangle {
    id: row
    property string icon: ""
    property string text: ""
    property string detail: ""
    property string hint: ""           // e.g. a key: shown as [X]
    property bool selected: false
    property color tint: Theme.foreground
    property bool navigable: true
    property bool kbFocus: false
    readonly property bool lit: kbFocus || ma.containsMouse
    signal clicked()
    function activate() { row.clicked() }

    Layout.fillWidth: true
    implicitWidth: content.implicitWidth + 24
    implicitHeight: 32
    color: lit ? row.tint : "transparent"

    Rectangle {
        visible: row.selected && !row.lit
        width: 4
        height: parent.height
        color: Theme.accent
    }

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 10
        Text {
            text: row.lit ? "▶" : " "
            color: Theme.background
            font.family: Theme.font
            font.pixelSize: 10
        }
        Icon {
            visible: row.icon !== ""
            text: row.icon
            color: row.lit ? Theme.background : row.selected ? Theme.accent : row.tint
        }
        Label {
            text: row.text
            color: row.lit ? Theme.background : row.tint
            font.bold: row.selected || row.lit
            Layout.fillWidth: true
        }
        Label {
            visible: row.detail !== ""
            text: row.detail
            color: row.lit ? Theme.background : Theme.muted
            font.pixelSize: Theme.fontSize - 2
        }
        Label {
            visible: row.hint !== ""
            text: "[" + row.hint + "]"
            color: row.lit ? Theme.background : Theme.muted
            font.pixelSize: Theme.fontSize - 3
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}

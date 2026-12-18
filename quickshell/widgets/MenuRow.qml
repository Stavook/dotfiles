import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: row
    property string icon: ""
    property string text: ""
    property string detail: ""
    property bool selected: false
    property int iconSize: 18
    property color tint: Theme.foreground
    property bool navigable: true
    property bool kbFocus: false
    readonly property bool lit: kbFocus || ma.containsMouse
    signal clicked()
    function activate() { row.clicked() }

    Layout.fillWidth: true
    implicitWidth: content.implicitWidth + 20
    implicitHeight: 34
    color: lit ? Theme.alpha(row.tint, 0.9) : "transparent"

    Rectangle {
        visible: row.selected && !row.lit
        width: 2
        height: parent.height
        color: Theme.accent
    }

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10
        Icon {
            visible: row.icon !== ""
            text: row.icon
            size: row.iconSize
            Layout.preferredWidth: 20
            color: row.lit ? Theme.background : row.selected ? Theme.accent : row.tint
        }
        Label {
            text: row.text
            font.pixelSize: Theme.textSize
            color: row.lit ? Theme.background : row.tint
            Layout.fillWidth: true
        }
        Label {
            visible: row.detail !== ""
            text: row.detail
            color: row.lit ? Theme.background : Theme.muted
            font.pixelSize: Theme.textSize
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

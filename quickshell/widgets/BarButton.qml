import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: btn
    property string icon: ""
    property string text: ""
    property color tint: Theme.foreground
    property color hoverTint: tint
    property bool active: false
    property bool inMenu: false
    property int hpad: inMenu ? 8 : 6
    property real iconSize: Theme.barFontSize
    readonly property bool hovered: mouse.containsMouse
    property bool navigable: inMenu
    property bool kbFocus: false
    function activate() { btn.clicked({ button: Qt.LeftButton }) }
    readonly property bool lit: inMenu && (kbFocus || hovered)
    readonly property bool menuOpen: !inMenu && Menus.current !== null && Menus.current.anchorItem === btn
    signal clicked(var mouse)
    signal scrolled(int step)

    implicitWidth: row.implicitWidth + hpad * 2
    implicitHeight: inMenu ? 28 : Theme.barHeight
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        visible: btn.inMenu
        anchors.fill: parent
        color: btn.lit ? Theme.foreground : btn.active ? Theme.accent : "transparent"
    }

    Rectangle {
        visible: btn.menuOpen
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: 10
        height: 2
        color: Theme.accent
    }

    Row {
        id: row
        anchors.centerIn: parent
        Icon {
            visible: btn.icon !== ""
            text: btn.icon
            size: btn.iconSize
            color: btn.inMenu && (btn.lit || btn.active) ? Theme.background
                 : btn.hovered ? btn.hoverTint : btn.tint
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: btn.text !== ""
            text: (btn.icon !== "" ? " " : "") + btn.text
            color: btn.inMenu && (btn.lit || btn.active) ? Theme.background
                 : btn.hovered ? btn.hoverTint : btn.tint
            font.pixelSize: btn.inMenu ? Theme.textSize : Theme.barFontSize
            anchors.verticalCenter: parent.verticalCenter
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

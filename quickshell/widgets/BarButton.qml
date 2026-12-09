import QtQuick
import QtQuick.Layouts
import qs.services

// Clickable item: an optional icon and text. On the bar it looks like the old
// waybar modules (18px, 6px padding, no background). Inside a dropdown set
// `inMenu: true` for the smaller size and a hover highlight.
Item {
    id: btn
    property string icon: ""
    property string text: ""
    property color tint: Theme.foreground
    property color hoverTint: tint
    property bool active: false
    property bool inMenu: false
    property int hpad: inMenu ? 8 : 6
    property real iconSize: inMenu ? 17 : Theme.barFontSize
    readonly property bool hovered: mouse.containsMouse
    // Keyboard navigation inside a Dropdown.
    property bool navigable: inMenu
    property bool kbFocus: false
    function activate() { btn.clicked({ button: Qt.LeftButton }) }
    readonly property bool lit: inMenu && (kbFocus || hovered)
    signal clicked(var mouse)
    signal scrolled(int step)

    implicitWidth: row.implicitWidth + hpad * 2
    implicitHeight: inMenu ? 28 : Theme.barHeight
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        visible: btn.inMenu
        anchors.fill: parent
        color: btn.lit ? Theme.foreground : btn.active ? Theme.accent : "transparent"
        border.width: btn.lit || btn.active ? 0 : 1
        border.color: Theme.alpha(Theme.foreground, 0.25)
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
            // A space between icon and text, as in the waybar formats.
            text: (btn.icon !== "" ? " " : "") + btn.text
            color: btn.inMenu && (btn.lit || btn.active) ? Theme.background
                 : btn.hovered ? btn.hoverTint : btn.tint
            font.pixelSize: btn.inMenu ? Theme.fontSize : Theme.barFontSize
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

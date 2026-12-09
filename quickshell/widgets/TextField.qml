import QtQuick
import QtQuick.Layouts
import qs.services

// One-line text input with a placeholder.
Rectangle {
    id: root
    property string placeholder: ""
    property alias echo: input.echoMode
    property alias text: input.text
    property alias input: input
    signal accepted(string text)
    property bool navigable: true
    property bool kbFocus: false

    Layout.fillWidth: true
    implicitHeight: 42
    color: Theme.alpha(Theme.darkerBg, 0.6)
    border.width: Theme.border
    border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)

    onVisibleChanged: if (visible) input.forceActiveFocus()

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.foreground
        selectionColor: Theme.accent
        cursorDelegate: Rectangle { width: 11; color: Theme.accent; visible: input.activeFocus
            SequentialAnimation on opacity { loops: Animation.Infinite; running: input.activeFocus
                NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 500 }
                NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 500 } } }
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        clip: true
        onAccepted: { root.accepted(text); text = ""; }
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text === ""
            text: root.placeholder
            color: Theme.muted
            font: input.font
        }
    }
}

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

    Layout.fillWidth: true
    implicitHeight: 38
    radius: 10
    color: Theme.alpha(Theme.foreground, 0.06)
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

    onVisibleChanged: if (visible) input.forceActiveFocus()

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.foreground
        selectionColor: Theme.accent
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

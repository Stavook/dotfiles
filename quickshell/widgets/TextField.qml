import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root
    property string placeholder: ""
    property alias echo: input.echoMode
    property alias text: input.text
    property alias input: input
    property bool revealable: false
    property bool revealed: false
    property bool persistent: false
    signal accepted(string text)
    signal revealToggled()
    property bool navigable: true
    property bool kbFocus: false

    Layout.fillWidth: true
    implicitHeight: 42
    color: Theme.alpha(Theme.darkerBg, 0.6)
    border.width: Theme.border
    border.color: input.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)

    onVisibleChanged: if (visible && !persistent) input.forceActiveFocus()

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: root.revealable ? 42 : 12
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
        onAccepted: { root.accepted(text); if (!root.persistent) text = ""; }
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text === ""
            text: root.placeholder
            color: Theme.muted
            font: input.font
        }
    }

    Item {
        id: eye
        property bool navigable: true
        property bool kbFocus: false
        function activate() { root.revealToggled() }

        visible: root.revealable
        anchors.right: parent.right
        width: 42
        height: parent.height

        Icon {
            anchors.centerIn: parent
            text: root.revealed ? "\uf070" : "\uf06e"
            color: eye.kbFocus || eyeArea.containsMouse ? Theme.accent : Theme.muted
        }

        MouseArea {
            id: eyeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.revealToggled()
        }
    }
}

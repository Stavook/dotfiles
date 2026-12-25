import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property string key: ""
    property string placeholder: ""
    property real keyWidth: 48
    property bool persistent: false
    property alias text: input.text
    property alias input: input
    property bool navigable: true
    property bool kbFocus: false
    signal accepted(string text)

    Layout.fillWidth: true
    implicitHeight: Theme.rowHeight

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    Label {
        x: 10
        width: root.keyWidth
        height: parent.height
        text: root.key.toUpperCase()
        color: Theme.muted
        font.pixelSize: Theme.labelSize
        font.letterSpacing: 1
    }

    TextInput {
        id: input
        x: root.keyWidth + 18
        width: parent.width - x - 10
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        color: root.persistent ? Theme.accent : Theme.foreground
        selectionColor: Theme.accent
        selectedTextColor: Theme.background
        font.family: Theme.font
        font.pixelSize: Theme.textSize
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            color: Theme.accent
            visible: input.activeFocus
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: input.activeFocus
                NumberAnimation { to: 1; duration: 0 }
                PauseAnimation { duration: 500 }
                NumberAnimation { to: 0; duration: 0 }
                PauseAnimation { duration: 500 }
            }
        }
        onAccepted: {
            root.accepted(text);
            if (!root.persistent) text = "";
        }
        Label {
            anchors.fill: parent
            visible: input.text === ""
            text: root.placeholder
            color: Theme.muted
            font.pixelSize: Theme.textSize
        }
    }
}

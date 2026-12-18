import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: card
    required property var entry
    property real now: Date.now()
    property bool expanded: false
    property bool navigable: true
    property bool kbFocus: false
    readonly property bool lit: kbFocus || mouse.containsMouse
    signal close()
    signal toggled()
    signal focused()
    function remove() { card.close() }
    function activate() { card.toggled() }
    onKbFocusChanged: if (kbFocus) focused()

    function ago(t) {
        const s = Math.floor((now - t) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + "m";
        if (s < 86400) return Math.floor(s / 3600) + "h";
        return Math.floor(s / 86400) + "d";
    }

    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + 12
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Label {
                text: card.entry.summary || card.entry.app
                textFormat: Text.PlainText
                color: card.lit ? Theme.background : card.entry.urgency === 2 ? Theme.red : Theme.foreground
                font.pixelSize: Theme.textSize
                wrapMode: card.expanded ? Text.Wrap : Text.NoWrap
                Layout.fillWidth: true
            }
            Label {
                text: card.ago(card.entry.time)
                color: card.lit ? Theme.background : Theme.muted
                font.pixelSize: Theme.textSize
                Layout.alignment: Qt.AlignTop
            }
        }
        Label {
            visible: text !== ""
            text: card.entry.body ?? ""
            textFormat: Text.StyledText
            color: card.lit ? Theme.background : Theme.muted
            font.pixelSize: Theme.textSize
            wrapMode: Text.Wrap
            maximumLineCount: card.expanded ? 20 : 1
            Layout.fillWidth: true
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? card.close() : card.toggled()
    }
}

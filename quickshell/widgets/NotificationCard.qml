import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: card
    required property var entry
    property string tag: ""
    property real now: Date.now()
    property bool expanded: false
    property bool navigable: true
    property bool kbFocus: false
    readonly property bool lit: kbFocus || mouse.containsMouse
    readonly property color soft: lit ? Theme.background : Theme.muted
    readonly property string body: (entry.body ?? "").trim()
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
    implicitHeight: title.height + (more.visible ? more.implicitHeight + 4 : 0)
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    Label {
        x: 10
        width: 48
        height: Theme.rowHeight
        text: card.ago(card.entry.time).toUpperCase()
        color: card.soft
        font.pixelSize: Theme.labelSize
        font.letterSpacing: 1
    }

    Item {
        id: line
        x: 66
        width: card.width - x - (app.visible ? app.width + 20 : 10)
        height: title.height

        Label {
            id: title
            width: card.expanded ? line.width : Math.min(implicitWidth, line.width)
            height: card.expanded ? Math.max(Theme.rowHeight, implicitHeight) : Theme.rowHeight
            text: card.entry.summary || card.entry.app
            textFormat: Text.PlainText
            color: card.lit ? Theme.background : Theme.foreground
            font.pixelSize: Theme.textSize
            wrapMode: card.expanded ? Text.Wrap : Text.NoWrap
        }
        Label {
            x: title.width + 10
            width: line.width - x
            height: Theme.rowHeight
            visible: !card.expanded && width > 30
            text: card.body.replace(/<br\s*\/?>|\s+/g, " ")
            textFormat: Text.StyledText
            color: card.soft
            font.pixelSize: Theme.textSize
        }
    }

    Label {
        id: app
        anchors.right: parent.right
        anchors.rightMargin: 10
        width: Math.min(implicitWidth, 100)
        height: Theme.rowHeight
        visible: card.tag !== ""
        text: card.tag.toUpperCase()
        color: card.soft
        font.pixelSize: Theme.labelSize
        font.letterSpacing: 1
    }

    Label {
        id: more
        x: 66
        y: title.height
        width: card.width - x - 10
        visible: card.expanded && card.body !== ""
        text: card.body
        textFormat: Text.StyledText
        color: card.soft
        font.pixelSize: Theme.textSize
        wrapMode: Text.Wrap
        maximumLineCount: 20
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

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services

// One notification: app icon or image, summary, body and age.
Rectangle {
    id: card
    required property var entry
    property bool live: false
    signal close()
    // In the history list: Delete removes it, Enter too.
    property bool navigable: !live
    property bool kbFocus: false
    function remove() { card.close() }
    function activate() { card.close() }

    implicitWidth: 380
    implicitHeight: row.implicitHeight + 20
    color: live ? "transparent" : Theme.alpha(Theme.foreground, 0.04)
    border.width: kbFocus ? 1 : 0
    border.color: Theme.accent

    // Urgency stripe on the left.
    Rectangle {
        width: 2
        height: parent.height
        color: card.entry.urgency === 2 ? Theme.red : card.entry.urgency === 0 ? Theme.muted : Theme.accent
    }

    function ago(t) {
        const s = Math.floor((Date.now() - t) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + "m";
        if (s < 86400) return Math.floor(s / 3600) + "h";
        return Math.floor(s / 86400) + "d";
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 10
        anchors.leftMargin: 14
        spacing: 10

        IconImage {
            Layout.alignment: Qt.AlignTop
            implicitSize: 36
            visible: source.toString() !== ""
            source: card.entry.image ? card.entry.image
                  : card.entry.icon ? Quickshell.iconPath(card.entry.icon, true) : ""
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: card.entry.summary || card.entry.app
                    font.bold: true
                    Layout.fillWidth: true
                }
                Label {
                    visible: !card.live
                    text: card.ago(card.entry.time)
                    color: Theme.muted
                    font.pixelSize: Theme.fontSize - 3
                }
            }
            Label {
                visible: text !== ""
                text: card.entry.body ?? ""
                textFormat: Text.StyledText
                color: Theme.dimFg
                font.pixelSize: Theme.fontSize - 2
                wrapMode: Text.Wrap
                maximumLineCount: 4
                Layout.fillWidth: true
            }
            Label {
                visible: card.entry.summary && card.entry.app
                text: card.entry.app ?? ""
                color: Theme.muted
                font.pixelSize: Theme.fontSize - 4
            }
        }

        Icon {
            Layout.alignment: Qt.AlignTop
            text: ""
            size: 14
            color: x.containsMouse ? Theme.foreground : Theme.muted
            MouseArea { id: x; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: card.close() }
        }
    }
}

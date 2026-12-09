import QtQuick
import qs.services

// The blocky frame every window uses: an accent title strip, a solid border
// and a hard offset shadow. Content goes inside; size comes from it.
Item {
    id: panel
    property string title: ""
    property string badge: ""          // small text on the right of the title strip
    property color accentColor: Theme.accent
    property int padding: 14
    default property alias content: body.data

    readonly property int frameWidth: body.childrenRect.width + padding * 2 + Theme.border * 2
    readonly property int frameHeight: header.height + body.childrenRect.height + padding * 2 + Theme.border * 2

    implicitWidth: frameWidth + Theme.shadow
    implicitHeight: frameHeight + Theme.shadow

    // Hard shadow, offset down-right.
    Rectangle {
        x: Theme.shadow
        y: Theme.shadow
        width: panel.frameWidth
        height: panel.frameHeight
        color: Theme.alpha(panel.accentColor, 0.30)
    }

    Rectangle {
        id: frame
        width: panel.frameWidth
        height: panel.frameHeight
        color: Theme.alpha(Theme.background, 0.97)
        border.width: Theme.border
        border.color: panel.accentColor

        Rectangle {
            id: header
            visible: panel.title !== ""
            x: Theme.border
            y: Theme.border
            width: parent.width - Theme.border * 2
            height: visible ? Theme.titleHeight : 0
            color: panel.accentColor

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "▚ " + panel.title.toUpperCase()
                color: Theme.background
                font.family: Theme.font
                font.pixelSize: 12
                font.bold: true
                font.letterSpacing: 2
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: panel.badge !== "" ? panel.badge.toUpperCase() : "▮▮▯"
                color: Theme.background
                font.family: Theme.font
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1
            }
        }

        Item {
            id: body
            x: Theme.border + panel.padding
            y: Theme.border + header.height + panel.padding
            width: childrenRect.width
            height: childrenRect.height
        }
    }
}

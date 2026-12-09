import QtQuick
import qs.services

// The frame every window uses: square, a thin accent border and a small hard
// shadow. Content goes inside; size comes from it.
Item {
    id: panel
    property color accentColor: Theme.accent
    property int padding: 10
    default property alias content: body.data

    readonly property int frameWidth: body.childrenRect.width + padding * 2 + Theme.border * 2
    readonly property int frameHeight: body.childrenRect.height + padding * 2 + Theme.border * 2

    implicitWidth: frameWidth + Theme.shadow
    implicitHeight: frameHeight + Theme.shadow

    // Hard shadow, offset down-right.
    Rectangle {
        x: Theme.shadow
        y: Theme.shadow
        width: panel.frameWidth
        height: panel.frameHeight
        color: Theme.alpha(Theme.darkerBg, 0.7)
    }

    Rectangle {
        width: panel.frameWidth
        height: panel.frameHeight
        color: Theme.alpha(Theme.background, 0.97)
        border.width: Theme.border
        border.color: Theme.alpha(panel.accentColor, 0.7)

        Item {
            id: body
            x: Theme.border + panel.padding
            y: Theme.border + panel.padding
            width: childrenRect.width
            height: childrenRect.height
        }
    }
}

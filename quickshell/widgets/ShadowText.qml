import QtQuick
import qs.services

Item {
    id: root

    property string text: ""
    property int size: 18
    property color color: Theme.foreground
    property int depth: Math.max(2, Math.round(size * 0.05))
    property int wrapWidth: 0
    readonly property int inkLeft: Math.round(ink.tightBoundingRect.x)
    readonly property int inkRight: Math.round(ink.advanceWidth - ink.tightBoundingRect.x - ink.tightBoundingRect.width)

    implicitWidth: front.width
    implicitHeight: front.height

    TextMetrics { id: ink; text: root.text; font: front.font }

    component Layer: Text {
        text: root.text
        width: root.wrapWidth > 0 ? Math.min(implicitWidth, root.wrapWidth) : implicitWidth
        wrapMode: root.wrapWidth > 0 ? Text.Wrap : Text.NoWrap
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: root.size
        font.bold: true
    }

    Layer { x: root.depth; y: root.depth; color: Theme.background }
    Layer { id: front; color: root.color }
}

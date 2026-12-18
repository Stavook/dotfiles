import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property bool active: true
    readonly property int gap: 2
    readonly property real cellH: (height - (Cava.range - 1) * gap) / Cava.range

    visible: Cava.available
    Layout.fillWidth: true
    implicitHeight: 64

    onActiveChanged: active ? Cava.acquire() : Cava.release()
    Component.onCompleted: if (active) Cava.acquire()
    Component.onDestruction: if (active) Cava.release()

    Row {
        anchors.fill: parent
        spacing: root.gap
        Repeater {
            model: Cava.bars
            Item {
                id: bar
                required property int index
                readonly property color tint: Cava.colorAt(index / (Cava.bars - 1))
                property real level: (Cava.levels[index] ?? 0) / Cava.steps
                Behavior on level { SmoothedAnimation { velocity: 40 } }
                width: (root.width - (Cava.bars - 1) * root.gap) / Cava.bars
                height: root.height

                Repeater {
                    model: Cava.range
                    Rectangle {
                        required property int index
                        readonly property real fill: Math.max(0, Math.min(1, bar.level - index))
                        width: bar.width
                        height: root.cellH
                        y: root.height - (index + 1) * root.cellH - index * root.gap
                        color: Theme.alpha(Theme.foreground, 0.06)

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: parent.height * parent.fill
                            color: bar.tint
                            opacity: 0.55 + 0.45 * parent.fill
                        }
                    }
                }
            }
        }
    }
}

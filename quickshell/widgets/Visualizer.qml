import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: root
    property bool active: true
    readonly property int gap: 2
    readonly property real cellH: (height - (Cava.range - 1) * gap) / Cava.range
    readonly property var palette: [Theme.blue, Theme.green, Theme.yellow, Theme.orange, Theme.red]

    function colorAt(t) {
        const p = t * (palette.length - 1);
        const i = Math.min(Math.floor(p), palette.length - 2);
        const f = p - i;
        const a = palette[i], b = palette[i + 1];
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1);
    }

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
                readonly property color tint: root.colorAt(index / (Cava.bars - 1))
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

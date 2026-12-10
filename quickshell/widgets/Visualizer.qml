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
            Column {
                id: bar
                required property int index
                readonly property int level: Cava.levels[index] ?? 0
                width: (root.width - (Cava.bars - 1) * root.gap) / Cava.bars
                height: root.height
                spacing: root.gap
                Repeater {
                    model: Cava.range
                    Rectangle {
                        required property int index
                        readonly property bool on: Cava.range - index <= bar.level
                        width: bar.width
                        height: root.cellH
                        color: on ? (index === Cava.range - bar.level ? Theme.foreground : Theme.accent)
                                  : Theme.alpha(Theme.foreground, 0.06)
                    }
                }
            }
        }
    }
}

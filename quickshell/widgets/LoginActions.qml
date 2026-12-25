import QtQuick
import qs.services

Row {
    id: root

    property var actions: []
    property bool shown: false
    readonly property Item first: items.count > 0 ? items.itemAt(0) : null
    readonly property bool held: {
        for (let i = 0; i < items.count; i++) if (items.itemAt(i)?.lit) return true;
        return false;
    }

    signal ran(var command)
    signal leave()

    spacing: 10

    function go(index) {
        if (index < 0) leave();
        else if (index < items.count) items.itemAt(index).forceActiveFocus();
    }

    Repeater {
        id: items
        model: root.actions

        Rectangle {
            id: item
            required property var modelData
            required property int index
            readonly property bool lit: activeFocus || mouse.containsMouse

            implicitWidth: label.implicitWidth + 20
            implicitHeight: 34
            color: lit ? Theme.foreground : "transparent"

            Keys.onPressed: e => {
                if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) root.go(index + 1);
                else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) root.go(index - 1);
                else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Up) root.leave();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.ran(modelData.command);
                else return;
                e.accepted = true;
            }

            Label {
                visible: !item.lit
                x: label.x + 2
                y: label.y + 2
                text: label.text
                font: label.font
                color: Theme.background
            }
            Label {
                id: label
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                text: item.modelData.text.toUpperCase()
                font.pixelSize: Theme.labelSize
                font.letterSpacing: 1
                font.bold: true
                color: item.lit ? Theme.background : Theme.foreground
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                enabled: root.shown
                hoverEnabled: true
                onClicked: root.ran(item.modelData.command)
            }
        }
    }
}

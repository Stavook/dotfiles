import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

ColumnLayout {
    id: root
    required property date now
    property int offset: 0
    readonly property date shown: new Date(now.getFullYear(), now.getMonth() + offset, 1)
    spacing: 0
    focus: true

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left) offset--;
        else if (e.key === Qt.Key_Right) offset++;
        else if (e.key === Qt.Key_Backspace) offset = 0;
    }

    MenuHeader {
        icon: "\ue063"
        title: Qt.formatDate(root.shown, "MMMM yyyy")
        onClicked: root.offset = 0
        BarButton { inMenu: true; implicitHeight: 26; icon: "\ue06e"; onClicked: root.offset-- }
        BarButton { inMenu: true; implicitHeight: 26; icon: "\ue06f"; onClicked: root.offset++ }
    }
    Separator { Layout.topMargin: 10 }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 0
        rowSpacing: 0
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                required property string modelData
                text: modelData.toUpperCase()
                color: Theme.muted
                font.pixelSize: Theme.labelSize
                font.letterSpacing: 1
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 34
            }
        }
        Repeater {
            model: 42
            Rectangle {
                required property int index
                readonly property int lead: (root.shown.getDay() + 6) % 7
                readonly property date day: new Date(root.shown.getFullYear(), root.shown.getMonth(), index - lead + 1)
                readonly property bool inMonth: day.getMonth() === root.shown.getMonth()
                readonly property bool today: day.toDateString() === root.now.toDateString()
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 34
                color: today ? Theme.accent : "transparent"
                Label {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.today ? Theme.background : parent.inMonth ? Theme.foreground : Theme.alpha(Theme.muted, 0.6)
                    font.bold: parent.today
                    font.pixelSize: Theme.textSize
                }
            }
        }
    }

    WheelHandler { onWheel: e => root.offset += e.angleDelta.y > 0 ? -1 : 1 }
}

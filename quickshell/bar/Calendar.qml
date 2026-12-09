import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

// Month grid. Arrows, scroll or the chevrons change month; Backspace or the
// title jumps back to today.
ColumnLayout {
    id: root
    required property date now
    property int offset: 0
    readonly property date shown: new Date(now.getFullYear(), now.getMonth() + offset, 1)
    spacing: 8
    focus: true

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left) offset--;
        else if (e.key === Qt.Key_Right) offset++;
        else if (e.key === Qt.Key_Backspace) offset = 0;
    }

    Label {
        text: Qt.formatDate(root.now, "dddd, d MMMM yyyy")
        color: Theme.dimFg
        font.pixelSize: Theme.fontSize - 2
        Layout.alignment: Qt.AlignHCenter
    }

    RowLayout {
        Layout.fillWidth: true
        BarButton { inMenu: true; icon: ""; onClicked: root.offset-- }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(root.shown, "MMMM yyyy")
            color: Theme.accent
            font.bold: true
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.offset = 0 }
        }
        BarButton { inMenu: true; icon: ""; onClicked: root.offset++ }
    }

    GridLayout {
        columns: 7
        columnSpacing: 2
        rowSpacing: 2
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                required property string modelData
                text: modelData
                color: Theme.muted
                font.pixelSize: Theme.fontSize - 3
                horizontalAlignment: Text.AlignHCenter
                Layout.preferredWidth: 34
            }
        }
        Repeater {
            // 6 weeks starting on the Monday on or before the 1st.
            model: 42
            Rectangle {
                required property int index
                readonly property int lead: (root.shown.getDay() + 6) % 7
                readonly property date day: new Date(root.shown.getFullYear(), root.shown.getMonth(), index - lead + 1)
                readonly property bool inMonth: day.getMonth() === root.shown.getMonth()
                readonly property bool today: day.toDateString() === root.now.toDateString()
                Layout.preferredWidth: 34
                Layout.preferredHeight: 30
                radius: 8
                color: today ? Theme.accent : "transparent"
                Label {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.today ? Theme.background : parent.inMonth ? Theme.foreground : Theme.alpha(Theme.muted, 0.6)
                    font.bold: parent.today
                    font.pixelSize: Theme.fontSize - 1
                }
            }
        }
    }

    WheelHandler { onWheel: e => root.offset += e.angleDelta.y > 0 ? -1 : 1 }
}

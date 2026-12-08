import QtQuick
import QtQuick.Layouts
import qs.services

// A rounded group on the bar. Children go in a row.
Rectangle {
    id: island
    default property alias content: row.data
    property int padding: 6
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight - 6
    radius: height / 2
    color: Theme.alpha(Theme.background, 0.86)
    border.width: 1
    border.color: Theme.alpha(Theme.foreground, 0.08)

    Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 2
    }
}

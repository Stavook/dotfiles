import QtQuick
import QtQuick.Layouts
import qs.services

// A group of items on the bar, in a row. No background or border: items sit
// straight on the wallpaper, as the old waybar did.
Item {
    id: island
    default property alias content: row.data
    property int padding: 0
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight

    Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 0
    }
}

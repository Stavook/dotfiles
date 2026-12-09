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

    RowLayout {
        id: row
        // Pinned left with no width animation, so nothing slides when a
        // title or item changes size.
        x: island.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
    }
}

import QtQuick
import QtQuick.Layouts
import qs.services

Item {
    id: island
    default property alias content: row.data
    property int padding: 0
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight

    RowLayout {
        id: row
        x: island.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
    }
}

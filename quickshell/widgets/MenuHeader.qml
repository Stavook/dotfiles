import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: root
    property string icon: ""
    property string title: ""
    default property alias trailing: trail.data

    Layout.fillWidth: true
    Layout.preferredHeight: 26
    spacing: 0

    Icon { text: root.icon; size: Theme.titleSize; Layout.leftMargin: 10; Layout.preferredWidth: 20 }
    Title { text: root.title; Layout.leftMargin: 8 }
    RowLayout { id: trail; spacing: 8; Layout.rightMargin: 12 }
}

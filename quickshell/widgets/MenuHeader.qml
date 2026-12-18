import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: root
    property string icon: ""
    property string title: ""
    property color iconColor: Theme.foreground
    signal clicked()
    default property alias trailing: trail.data

    Layout.fillWidth: true
    Layout.preferredHeight: 26
    spacing: 0

    Icon { text: root.icon; size: Theme.titleSize; color: root.iconColor; Layout.leftMargin: 10; Layout.preferredWidth: 20 }
    Title { text: root.title; Layout.leftMargin: 8; TapHandler { onTapped: root.clicked() } }
    RowLayout { id: trail; spacing: 8; Layout.rightMargin: 12 }
}

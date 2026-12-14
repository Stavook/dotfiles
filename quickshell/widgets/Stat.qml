import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: stat
    property string key: ""
    property string value: ""
    readonly property bool full: hover.hovered && valueLabel.implicitWidth > width - 72
    Layout.fillWidth: true
    Layout.preferredWidth: Theme.menuWidth / 2
    implicitHeight: 34
    spacing: 8
    HoverHandler { id: hover }
    Label { visible: !stat.full; text: stat.key.toUpperCase(); color: Theme.muted; font.pixelSize: Theme.labelSize; font.letterSpacing: 1; Layout.leftMargin: 10; Layout.preferredWidth: 48 }
    Label { id: valueLabel; text: stat.value; font.pixelSize: Theme.textSize; Layout.fillWidth: true; Layout.leftMargin: stat.full ? 10 : 0; Layout.rightMargin: 6 }
}

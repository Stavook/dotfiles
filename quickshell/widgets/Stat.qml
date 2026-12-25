import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: stat
    property string key: ""
    property string value: ""
    property color keyColor: Theme.muted
    property color valueColor: Theme.foreground
    readonly property bool full: hover.hovered && valueLabel.implicitWidth > width - 72
    Layout.fillWidth: true
    Layout.preferredWidth: Theme.menuWidth / 2
    Layout.preferredHeight: Theme.rowHeight
    spacing: 8
    HoverHandler { id: hover }
    Label { visible: !stat.full; text: stat.key.toUpperCase(); color: stat.keyColor; font.pixelSize: Theme.labelSize; font.letterSpacing: 1; Layout.leftMargin: 10; Layout.preferredWidth: 48 }
    Label { id: valueLabel; text: stat.value; color: stat.valueColor; font.pixelSize: Theme.textSize; Layout.fillWidth: true; Layout.leftMargin: stat.full ? 10 : 0; Layout.rightMargin: 6 }
}

import QtQuick
import QtQuick.Layouts
import qs.services

// Section label inside a panel: uppercase, spaced, with a rule after it.
RowLayout {
    id: root
    property string text: ""
    property color color: Theme.accent
    Layout.fillWidth: true
    Layout.topMargin: 4
    Layout.bottomMargin: 2
    spacing: 8
    Label {
        text: "// " + root.text.toUpperCase()
        color: root.color
        font.bold: true
        font.pixelSize: Theme.fontSize - 3
        font.letterSpacing: 2
    }
    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Theme.alpha(root.color, 0.4)
    }
}

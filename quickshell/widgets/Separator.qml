import QtQuick
import QtQuick.Layouts
import qs.services

// Thin line between groups of menu rows.
Rectangle {
    Layout.fillWidth: true
    Layout.topMargin: 4
    Layout.bottomMargin: 4
    implicitHeight: 1
    color: Theme.alpha(Theme.foreground, 0.12)
}

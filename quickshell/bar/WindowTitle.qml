import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.widgets

// Title of the focused window, only on the monitor it's on.
Label {
    required property var screen
    readonly property var win: Hyprland.activeToplevel
    readonly property bool here: win !== null && win.monitor === Hyprland.monitorFor(screen)
    visible: here && text !== ""
    text: here ? win.title : ""
    Layout.maximumWidth: 320
    color: Theme.dimFg
    leftPadding: 6
    rightPadding: 8
}

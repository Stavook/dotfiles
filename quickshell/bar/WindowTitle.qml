import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.widgets

Label {
    required property var screen
    readonly property var win: Hyprland.activeToplevel
    readonly property bool here: win !== null && win.workspace !== null
        && win.workspace === Hyprland.focusedWorkspace
        && win.monitor === Hyprland.monitorFor(screen)
    visible: here && text !== ""
    text: !here ? "" : win.title.length > 30 ? win.title.slice(0, 29) + "…" : win.title
    color: Theme.foreground
    font.pixelSize: Theme.barFontSize
    leftPadding: 10
    rightPadding: 10
}

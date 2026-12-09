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
    // activeToplevel keeps the last window after switching to an empty
    // workspace, so also require it to be on the focused workspace.
    readonly property bool here: win !== null && win.workspace !== null
        && win.workspace === Hyprland.focusedWorkspace
        && win.monitor === Hyprland.monitorFor(screen)
    visible: here && text !== ""
    // At most 30 characters, as waybar's max-length did.
    text: !here ? "" : win.title.length > 30 ? win.title.slice(0, 29) + "…" : win.title
    color: Theme.foreground
    font.pixelSize: Theme.barFontSize
    leftPadding: 10
    rightPadding: 10
}

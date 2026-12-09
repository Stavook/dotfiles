import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import qs.services
import qs.widgets

// Polkit agent (replaces hyprpolkitagent): the password prompt apps get when
// they ask for admin rights, e.g. `pkexec tlp` from the battery menu.
Scope {
    id: root

    PolkitAgent { id: agent }

    PanelWindow {
        id: win
        readonly property var flow: agent.flow
        visible: agent.isActive && flow !== null

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.namespace: "quickshell-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: Theme.alpha(Theme.darkerBg, 0.5)

        onVisibleChanged: if (visible) field.input.forceActiveFocus()

        Panel {
            x: (win.width - implicitWidth) / 2
            y: (win.height - implicitHeight) / 2
            title: "authentication required"
            badge: "polkit"
            accentColor: Theme.orange
            padding: 18

            ColumnLayout {
                id: col
                width: 420
                spacing: 10

                RowLayout {
                    spacing: 12
                    Icon { text: ""; size: 26; color: Theme.orange }
                    Label { text: "> ADMIN RIGHTS REQUESTED"; font.bold: true; font.letterSpacing: 2; color: Theme.orange }
                }
                Label {
                    text: win.flow?.message ?? ""
                    wrapMode: Text.Wrap
                    color: Theme.dimFg
                    Layout.fillWidth: true
                }
                Label {
                    visible: text !== ""
                    text: win.flow?.supplementaryMessage ?? ""
                    color: win.flow?.supplementaryIsError ? Theme.red : Theme.muted
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Label {
                    visible: win.flow?.failed ?? false
                    text: "Wrong password, try again"
                    color: Theme.red
                }
                TextField {
                    id: field
                    placeholder: (win.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    echo: win.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    onAccepted: t => win.flow?.submit(t)
                    input.Keys.onEscapePressed: win.flow?.cancelAuthenticationRequest()
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    MenuRow {
                        text: "Cancel"
                        hint: "Esc"
                        Layout.fillWidth: false
                        onClicked: win.flow?.cancelAuthenticationRequest()
                    }
                    MenuRow {
                        text: "Authenticate"
                        hint: "Enter"
                        Layout.fillWidth: false
                        selected: true
                        onClicked: { win.flow?.submit(field.text); field.text = ""; }
                    }
                }
            }
        }
    }
}

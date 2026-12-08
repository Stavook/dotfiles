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

        Rectangle {
            anchors.centerIn: parent
            width: 440
            height: col.implicitHeight + 40
            radius: Theme.radius + 6
            color: Theme.alpha(Theme.background, 0.97)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.6)

            ColumnLayout {
                id: col
                anchors.fill: parent
                anchors.margins: 20
                spacing: 10

                RowLayout {
                    spacing: 12
                    Icon { text: ""; size: 26; color: Theme.accent }
                    Heading { text: "Authentication required"; Layout.bottomMargin: 0 }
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
                        Layout.fillWidth: false
                        onClicked: win.flow?.cancelAuthenticationRequest()
                    }
                    MenuRow {
                        text: "Authenticate"
                        Layout.fillWidth: false
                        selected: true
                        onClicked: { win.flow?.submit(field.text); field.text = ""; }
                    }
                }
            }
        }
    }
}

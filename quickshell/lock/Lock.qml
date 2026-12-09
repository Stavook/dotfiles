import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.services
import qs.widgets

// Lock screen. `qs ipc call lock lock` locks (hypridle's lock_cmd and
// `loginctl lock-session` go through that). The password is checked by PAM
// with the stock "login" config. If the shell crashes while locked, Hyprland
// keeps the session locked; run `qs` again from a TTY to get the prompt back
// (hyprland.lua allows restoring the lock).
Scope {
    id: root
    property string wallpaper: ""
    property string error: ""
    property bool busy: false

    function lock() {
        if (sessionLock.locked) return;
        wallFinder.running = true;
        error = "";
        sessionLock.locked = true;
    }

    function tryUnlock(password) {
        if (busy || password === "") return;
        busy = true;
        error = "";
        pam.pending = password;
        pam.start();
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock() }
    }

    // Newest Aether wallpaper.
    Process {
        id: wallFinder
        command: ["sh", "-c", "ls -t \"$HOME/.config/aether/theme/backgrounds/\"* 2>/dev/null | head -1"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.wallpaper = text.trim() }
    }

    PamContext {
        id: pam
        property string pending: ""
        onResponseRequiredChanged: {
            if (responseRequired) { respond(pending); pending = ""; }
        }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) sessionLock.locked = false;
            else root.error = "Wrong password";
        }
        onError: err => { root.busy = false; root.error = "Authentication error"; }
    }

    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            id: surface
            color: Theme.background

            Image {
                id: wall
                anchors.fill: parent
                source: root.wallpaper ? "file://" + root.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: wall
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                brightness: -0.35
            }

            SystemClock { id: clock; precision: SystemClock.Seconds }

            ColumnLayout {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -60
                spacing: 6

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    font.pixelSize: 120
                    font.bold: true
                    font.letterSpacing: 6
                    color: Theme.accent
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(clock.date, "dddd dd.MM.yyyy").toUpperCase()
                    font.pixelSize: 20
                    font.letterSpacing: 4
                    color: Theme.dimFg
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 40
                    text: "▚ SESSION LOCKED // " + Quickshell.env("USER").toUpperCase()
                    font.pixelSize: 16
                    font.bold: true
                    font.letterSpacing: 3
                    color: Theme.background
                    padding: 6
                    leftPadding: 12
                    rightPadding: 12
                    Rectangle { anchors.fill: parent; z: -1; color: root.error ? Theme.red : Theme.accent }
                }

                Rectangle {
                    id: field
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    implicitWidth: 340
                    implicitHeight: 48
                    color: Theme.alpha(Theme.background, 0.9)
                    border.width: Theme.border
                    border.color: root.error ? Theme.red : root.busy ? Theme.orange : Theme.accent

                    property real shake: 0
                    transform: Translate { x: field.shake }
                    SequentialAnimation {
                        id: shakeAnim
                        loops: 2
                        NumberAnimation { target: field; property: "shake"; to: 10; duration: 50 }
                        NumberAnimation { target: field; property: "shake"; to: -10; duration: 100 }
                        NumberAnimation { target: field; property: "shake"; to: 0; duration: 50 }
                    }
                    Connections {
                        target: root
                        function onErrorChanged() { if (root.error) shakeAnim.start() }
                    }

                    TextInput {
                        id: pass
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        verticalAlignment: TextInput.AlignVCenter
                        horizontalAlignment: TextInput.AlignHCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "■"
                        color: Theme.foreground
                        font.family: Theme.font
                        font.pixelSize: 18
                        focus: true
                        enabled: !root.busy
                        Component.onCompleted: forceActiveFocus()
                        onTextChanged: if (text !== "") root.error = ""
                        onAccepted: { root.tryUnlock(text); text = ""; }
                        Keys.onEscapePressed: text = ""

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            visible: pass.text === ""
                            text: root.busy ? "> CHECKING…" : "> PASSWORD_"
                            color: Theme.muted
                            font: pass.font
                        }
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.error
                    color: Theme.red
                    opacity: root.error ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                }
            }
        }
    }
}

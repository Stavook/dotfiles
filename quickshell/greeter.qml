import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import qs.services
import qs.widgets

ShellRoot {
    id: root

    property string error: ""
    property string notice: ""
    property string pending: ""
    property bool busy: false

    readonly property string user: {
        const people = passwd.text().split("\n").map(line => line.split(":"))
            .filter(p => p.length === 7 && p[2] >= 1000 && p[2] < 60000 && !/(nologin|false)$/.test(p[6]))
            .sort((a, b) => a[2] - b[2]);
        return people.length > 0 ? people[0][0] : "";
    }

    function login(password) {
        if (busy || password === "") return;
        if (!Greetd.available) {
            error = "Preview only, Esc closes it";
            return;
        }
        busy = true;
        error = "";
        notice = "";
        pending = password;
        Greetd.createSession(user);
    }

    function fail(message) {
        busy = false;
        pending = "";
        error = message;
    }

    function run(command) {
        if (Greetd.available) Quickshell.execDetached(command);
        else error = "Preview only, Esc closes it";
    }

    FileView {
        id: passwd
        path: "/etc/passwd"
        blockLoading: true
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                root.notice = message;
                return;
            }
            const password = root.pending;
            root.pending = "";
            Greetd.respond(password);
        }
        function onAuthFailure(message) { root.fail(root.notice || "Wrong password") }
        function onError(message) { root.fail("Login failed") }
        function onReadyToLaunch() {
            Greetd.launch(["start-hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland",
                                               "XDG_SESSION_DESKTOP=Hyprland", "DESKTOP_SESSION=hyprland"]);
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.background
            WlrLayershell.namespace: "greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            LoginFace {
                id: face
                anchors.fill: parent
                wallpaper: Quickshell.env("GREETER_DATA") + "/wallpaper"
                user: root.user
                error: root.error
                busy: root.busy
                below: actions.count > 0 ? actions.itemAt(0) : null
                onSubmitted: password => root.login(password)
                onEdited: root.error = ""
                onCancelled: if (!Greetd.available) Qt.quit()
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 40
                spacing: 10

                Repeater {
                    id: actions
                    model: [
                        { text: "Suspend", command: ["systemctl", "suspend"] },
                        { text: "Reboot", command: ["systemctl", "reboot"] },
                        { text: "Shut down", command: ["systemctl", "poweroff"] }
                    ]

                    Rectangle {
                        id: action
                        required property var modelData
                        required property int index
                        readonly property bool lit: activeFocus || mouse.containsMouse

                        implicitWidth: label.implicitWidth + 20
                        implicitHeight: 34
                        color: lit ? Theme.foreground : "transparent"

                        KeyNavigation.left: index > 0 ? actions.itemAt(index - 1) : null
                        KeyNavigation.right: index < actions.count - 1 ? actions.itemAt(index + 1) : null
                        KeyNavigation.tab: KeyNavigation.right
                        KeyNavigation.backtab: KeyNavigation.left
                        Keys.onUpPressed: face.focusField()
                        Keys.onEscapePressed: face.focusField()
                        Keys.onReturnPressed: root.run(modelData.command)
                        Keys.onEnterPressed: root.run(modelData.command)

                        Label {
                            id: label
                            anchors.centerIn: parent
                            text: action.modelData.text.toUpperCase()
                            font.pixelSize: Theme.labelSize
                            font.letterSpacing: 1
                            color: action.lit ? Theme.background : Theme.dimFg
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.run(action.modelData.command)
                        }
                    }
                }
            }
        }
    }
}

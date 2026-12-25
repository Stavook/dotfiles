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
    property bool granted: false
    readonly property var actions: [
        { text: "Suspend", command: ["systemctl", "suspend"] },
        { text: "Reboot", command: ["systemctl", "reboot"] },
        { text: "Shut down", command: ["systemctl", "poweroff"] }
    ]

    readonly property var users: passwd.text().split("\n").map(line => line.split(":"))
        .filter(p => p.length === 7 && p[2] >= 1000 && p[2] < 60000 && !/(nologin|false)$/.test(p[6]))
        .sort((a, b) => a[2] - b[2])
        .map(p => p[0])
    property string user: ""

    Component.onCompleted: {
        const before = last.text().trim();
        user = users.includes(before) ? before : users[0] ?? "";
    }

    function login(password) {
        if (busy || password === "") return;
        busy = true;
        error = "";
        if (!Greetd.available) {
            rehearsal.right = password === "open";
            rehearsal.start();
            return;
        }
        notice = "";
        pending = password;
        Greetd.createSession(user);
    }

    function fail(message) {
        granted = false;
        busy = false;
        pending = "";
        error = message;
    }

    function run(command) {
        if (Greetd.available) Quickshell.execDetached(command);
        else console.info("preview, not running:", command.join(" "));
    }

    FileView {
        id: passwd
        path: "/etc/passwd"
        blockLoading: true
    }

    FileView {
        id: last
        path: Quickshell.env("GREETER_STATE") ? Quickshell.env("GREETER_STATE") + "/last-user" : ""
        blockLoading: true
        blockWrites: true
        printErrors: false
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
            last.setText(root.user + "\n");
            root.granted = true;
            departure.start();
        }
    }

    Timer {
        id: departure
        interval: 450
        onTriggered: {
            if (!Greetd.available) {
                Qt.quit();
                return;
            }
            Greetd.launch(["start-hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland",
                                               "XDG_SESSION_DESKTOP=Hyprland", "DESKTOP_SESSION=hyprland"]);
        }
    }

    Timer {
        id: rehearsal
        property bool right: false
        interval: 900
        onTriggered: {
            if (!right) {
                root.fail("Wrong password");
                return;
            }
            root.granted = true;
            departure.start();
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
                anchors.fill: parent
                wallpaper: Quickshell.env("GREETER_DATA") + "/wallpaper"
                user: root.user
                users: root.users
                actions: root.actions
                error: root.error
                busy: root.busy
                granted: root.granted
                onSubmitted: password => root.login(password)
                onEdited: root.error = ""
                onChose: name => { root.error = ""; root.user = name; }
                onRan: command => root.run(command)
                onCancelled: if (!Greetd.available) Qt.quit()
            }
        }
    }
}

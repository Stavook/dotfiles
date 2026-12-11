pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property var names: ["power-saver", "balanced", "performance"]
    readonly property var labels: ["Power saver", "Balanced", "Performance"]
    readonly property var gpu: ["radeon", "nvidia", "nvidia"]
    property bool available: false
    property string profile: ""
    readonly property int index: names.indexOf(profile)

    function set(i) {
        root.profile = names[i];
        apply.restart();
    }

    Timer {
        id: apply
        interval: 700
        onTriggered: {
            const i = root.index;
            store.setText(root.names[i]);
            Quickshell.execDetached(["sh", "-c", `pkexec tlp ${root.names[i]} && echo ${root.gpu[i]} > "$HOME/.cache/gpu-mode"`]);
        }
    }

    Process {
        command: ["sh", "-c", "command -v tlp"]
        running: true
        onExited: code => root.available = code === 0
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.cache/tlp-profile"
        printErrors: false
        onLoaded: root.profile = text().trim()
    }
}

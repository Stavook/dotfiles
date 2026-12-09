import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.widgets

// Share files between my devices (SUPER+D, `qs ipc call menu toggle share`).
// ~/Share is a Syncthing folder; scripts/share.py talks to Syncthing. In the
// menu: switch each paired device on or off for the folder, add files (picker
// or drag and drop onto the menu), open recent files, pair a new device.
BarButton {
    id: root
    icon: ""
    tint: st.state === "syncing" ? Theme.orange : Theme.foreground
    onClicked: menu.toggle()

    property var st: ({ ready: false, devices: [], files: [], count: 0 })
    property bool pairing: false
    property string message: ""
    readonly property string script: Quickshell.shellDir + "/scripts/share.py"

    function refresh() { if (!statusProc.running) statusProc.running = true; }
    function run(args) {
        actionProc.command = ["python3", root.script].concat(args);
        actionProc.running = true;
    }

    Process {
        id: statusProc
        command: ["python3", root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (d.ok === false) root.message = "syncthing: " + d.error;
                    else { root.st = d; if (root.message.startsWith("syncthing")) root.message = ""; }
                } catch (e) {}
            }
        }
    }
    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (d.ok === false) root.message = d.error;
                    else if (d.copied !== undefined) root.message = `copied ${d.copied} item(s)`;
                } catch (e) {}
                root.refresh();
            }
        }
    }
    // File picker; the chosen paths come back one per line.
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Share files"]
        stdout: StdioCollector {
            onStreamFinished: {
                const paths = text.split("\n").filter(p => p !== "");
                if (paths.length) root.run(["add"].concat(paths));
            }
        }
    }
    Timer { interval: menu.open ? 3000 : 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    Dropdown {
        id: menu
        anchorItem: root
        name: "share"
        onOpenChanged: if (open) { root.refresh(); root.message = ""; root.pairing = false; }

        // Drop files from a file manager anywhere on the menu to share them.
        DropArea {
            width: shareCol.implicitWidth
            height: shareCol.implicitHeight
            onDropped: d => { if (d.hasUrls) root.run(["add"].concat(d.urls.map(u => u.toString()))); }
        }

        ColumnLayout {
            id: shareCol
            width: 280
            spacing: 0

            MenuRow {
                visible: !root.st.ready
                icon: ""
                text: "Set up ~/Share"
                detail: "creates the folder"
                onClicked: root.run(["setup"])
            }

            Heading { text: "devices" }
            Repeater {
                model: root.st.devices
                delegate: MenuRow {
                    required property var modelData
                    icon: modelData.name.toLowerCase().match(/phone|pixel|android/) ? ""
                        : modelData.name.toLowerCase().match(/pi|server|nas/) ? "" : ""
                    text: modelData.name
                    detail: !modelData.shared ? "off" : modelData.online ? (modelData.completion !== null && modelData.completion < 100 ? modelData.completion + "%" : "on") : "offline"
                    selected: modelData.shared
                    tint: modelData.online ? Theme.foreground : Theme.muted
                    onClicked: root.run(["toggle", modelData.id])
                }
            }
            Label {
                visible: root.st.devices.length === 0
                text: "no paired devices yet"
                color: Theme.muted
                Layout.leftMargin: 12
            }

            Heading { visible: root.st.count > 0; text: "recent" }
            Repeater {
                model: root.st.files.slice(0, 5)
                delegate: MenuRow {
                    required property var modelData
                    icon: modelData.dir ? "" : ""
                    text: modelData.name.length > 26 ? modelData.name.slice(0, 25) + "…" : modelData.name
                    onClicked: { menu.open = false; Quickshell.execDetached(["xdg-open", modelData.path]); }
                }
            }

            Separator {}
            MenuRow { icon: ""; text: "Add files…"; onClicked: picker.running = true }
            MenuRow { icon: ""; text: "Open ~/Share"; onClicked: { menu.open = false; Quickshell.execDetached(["xdg-open", root.st.path ?? (Quickshell.env("HOME") + "/Share")]); } }
            MenuRow {
                icon: ""
                text: "Copy device ID"
                onClicked: { Quickshell.execDetached(["wl-copy", root.st.myId ?? ""]); root.message = "copied"; }
            }
            MenuRow { icon: ""; text: "Pair device…"; selected: root.pairing; onClicked: root.pairing = !root.pairing }
            TextField {
                visible: root.pairing
                placeholder: "paste its device ID, Enter"
                onAccepted: t => { root.run(["pair", t]); root.pairing = false; }
            }

            Label {
                visible: root.message !== ""
                text: "> " + root.message
                color: root.message.startsWith("syncthing") || root.message.startsWith("not") ? Theme.red : Theme.accent
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.topMargin: 6
                font.pixelSize: Theme.fontSize - 3
            }
        }
    }
}

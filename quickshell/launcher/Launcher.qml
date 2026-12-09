import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.widgets

// App launcher (SUPER+SPACE, `qs ipc call launcher toggle`). One column:
// search on top, then the apps under collapsible categories (from their
// desktop files). Typing shows every match, categories opened.
//   Up/Down     move                 Enter     launch / open-close category
//   Right/Left  open / close         Escape    clear search, then close
PanelWindow {
    id: root
    property bool open: false
    property int selected: 0
    property var expanded: ({})

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property CloseOnSwitch closer: CloseOnSwitch { active: root.open; onSwitched: root.open = false }
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.alpha(Theme.darkerBg, 0.4)

    function toggle() {
        open = !open;
        if (open) { search.text = ""; selected = 0; expanded = ({}); search.input.forceActiveFocus(); }
    }

    // An app goes in the first group whose categories it has; "Other" takes the rest.
    readonly property var groups: [
        { name: "Internet",    cats: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging", "P2P", "FileTransfer"] },
        { name: "Development", cats: ["Development", "IDE", "Building", "Debugger", "RevisionControl"] },
        { name: "Games",       cats: ["Game"] },
        { name: "Media",       cats: ["AudioVideo", "Audio", "Video", "Player", "Music", "Recorder"] },
        { name: "Graphics",    cats: ["Graphics", "Photography", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics"] },
        { name: "Office",      cats: ["Office", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "Finance", "Education", "Science"] },
        { name: "System",      cats: ["System", "Settings", "Monitor", "PackageManager", "HardwareSettings", "Security", "DesktopSettings"] },
        { name: "Utilities",   cats: ["Utility", "TerminalEmulator", "FileManager", "TextEditor", "Archiving", "Accessibility", "Core"] },
        { name: "Other",       cats: [] }
    ]

    function groupOf(app) {
        const cats = app.categories ?? [];
        for (let i = 0; i < groups.length - 1; i++)
            if (groups[i].cats.some(c => cats.includes(c))) return i;
        return groups.length - 1;
    }

    function score(app, q) {
        const name = app.name.toLowerCase();
        if (name.startsWith(q)) return 100 - name.length / 100;
        if (name.split(/\s+/).some(w => w.startsWith(q))) return 80;
        if (name.includes(q)) return 60;
        const extra = `${app.genericName} ${app.comment} ${(app.keywords ?? []).join(" ")}`.toLowerCase();
        if (extra.includes(q)) return 30;
        // Letters in order, like "ff" for Firefox.
        let i = 0;
        for (const ch of name) if (ch === q[i]) i++;
        return i === q.length ? 10 : 0;
    }

    readonly property string query: search.text.trim().toLowerCase()

    // Flat list of what's shown: category headers and the apps under open ones.
    readonly property var rows: {
        const byGroup = groups.map(() => []);
        for (const a of DesktopEntries.applications.values) {
            if (a.noDisplay) continue;
            const s = query === "" ? 1 : score(a, query);
            if (s > 0) byGroup[groupOf(a)].push({ app: a, s: s });
        }
        const out = [];
        groups.forEach((g, i) => {
            const list = byGroup[i];
            if (list.length === 0) return;
            const isOpen = query !== "" || expanded[g.name] === true;
            out.push({ header: true, name: g.name, count: list.length, open: isOpen });
            if (!isOpen) return;
            list.sort((a, b) => query === "" ? a.app.name.localeCompare(b.app.name) : b.s - a.s)
                .forEach(r => out.push({ header: false, app: r.app, group: g.name }));
        });
        return out;
    }

    // While searching, start on the best match rather than the first header.
    onQueryChanged: selected = query === "" ? 0 : Math.max(0, rows.findIndex(r => !r.header))

    function setOpen(name, value) {
        const e = Object.assign({}, expanded);
        e[name] = value;
        expanded = e;
    }
    function moveSel(step) {
        if (rows.length === 0) return;
        selected = Math.max(0, Math.min(rows.length - 1, selected + step));
        list.positionViewAtIndex(selected, ListView.Contain);
    }
    function activate(i) {
        const r = rows[i];
        if (!r) return;
        if (r.header) { if (query === "") setOpen(r.name, !r.open); }
        else { r.app.execute(); open = false; }
    }
    function openCurrent(value) {
        const r = rows[selected];
        if (!r || query !== "") return;
        const name = r.header ? r.name : r.group;
        setOpen(name, value);
        if (!value) selected = rows.findIndex(x => x.header && x.name === name);
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
    }

    MouseArea { anchors.fill: parent; onClicked: root.open = false }

    Panel {
        x: (root.width - implicitWidth) / 2
        y: root.height * 0.18

        MouseArea { width: 420; height: 460 }   // keep clicks inside

        ColumnLayout {
            width: 420
            height: 460
            spacing: 6

            TextField {
                id: search
                navigable: false
                placeholder: "search"
                input.Keys.onPressed: e => {
                    switch (e.key) {
                    case Qt.Key_Escape:
                        if (search.text !== "") search.text = ""; else root.open = false;
                        break;
                    case Qt.Key_Down: case Qt.Key_Tab: root.moveSel(1); break;
                    case Qt.Key_Up: case Qt.Key_Backtab: root.moveSel(-1); break;
                    case Qt.Key_PageDown: root.moveSel(8); break;
                    case Qt.Key_PageUp: root.moveSel(-8); break;
                    case Qt.Key_Right:
                        if (search.text !== "") return;
                        root.openCurrent(true); break;
                    case Qt.Key_Left:
                        if (search.text !== "") return;
                        root.openCurrent(false); break;
                    case Qt.Key_Return: case Qt.Key_Enter: root.activate(root.selected); break;
                    default: return;
                    }
                    e.accepted = true;
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.rows
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.selected
                    width: list.width
                    height: modelData.header ? 26 : 32
                    color: current ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: row.modelData.header ? 6 : 22
                        anchors.rightMargin: 8
                        spacing: 8

                        // Category header.
                        Label {
                            visible: row.modelData.header
                            text: (row.modelData.open ? "▾ " : "▸ ") + (row.modelData.name ?? "")
                            color: row.current ? Theme.background : Theme.accent
                            font.pixelSize: Theme.fontSize - 2
                            Layout.fillWidth: true
                        }
                        Label {
                            visible: row.modelData.header
                            text: row.modelData.count ?? ""
                            color: row.current ? Theme.background : Theme.muted
                            font.pixelSize: Theme.fontSize - 4
                        }

                        // App.
                        IconImage {
                            visible: !row.modelData.header
                            implicitSize: 20
                            source: row.modelData.header ? "" : Quickshell.iconPath(row.modelData.app.icon, "application-x-executable")
                        }
                        Label {
                            visible: !row.modelData.header
                            text: row.modelData.header ? "" : row.modelData.app.name
                            color: row.current ? Theme.background : Theme.foreground
                            Layout.fillWidth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.selected = row.index
                        onClicked: root.activate(row.index)
                    }
                }
            }

            Label {
                visible: root.rows.length === 0
                text: "no match"
                color: Theme.muted
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}

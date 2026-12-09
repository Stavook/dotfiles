import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.widgets

// App launcher (SUPER+SPACE, `qs ipc call launcher toggle`). Apps are grouped
// by their desktop-file categories in a column on the left.
//   type        search all apps            Left/Right, Tab   change category
//   Up/Down     move                       PgUp/PgDn         jump 8
//   Enter       launch                     Escape            close (or clear search)
PanelWindow {
    id: root
    property bool open: false
    property int selected: 0
    property int category: 0

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.alpha(Theme.darkerBg, 0.55)

    function toggle() {
        open = !open;
        if (open) { search.text = ""; selected = 0; category = 0; search.input.forceActiveFocus(); }
    }

    // Groups, in order, by freedesktop main/additional categories. An app goes
    // in the first group that matches; "Other" catches the rest.
    readonly property var groups: [
        { name: "All",         icon: "", cats: [] },
        { name: "Internet",    icon: "", cats: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging", "P2P", "FileTransfer"] },
        { name: "Development", icon: "", cats: ["Development", "IDE", "Building", "Debugger", "RevisionControl"] },
        { name: "Games",       icon: "", cats: ["Game"] },
        { name: "Media",       icon: "", cats: ["AudioVideo", "Audio", "Video", "Player", "Music", "Recorder"] },
        { name: "Graphics",    icon: "", cats: ["Graphics", "Photography", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics"] },
        { name: "Office",      icon: "", cats: ["Office", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "Finance", "Education", "Science"] },
        { name: "System",      icon: "", cats: ["System", "Settings", "Monitor", "PackageManager", "HardwareSettings", "Security", "DesktopSettings"] },
        { name: "Utilities",   icon: "", cats: ["Utility", "TerminalEmulator", "FileManager", "TextEditor", "Archiving", "Accessibility", "Core"] },
        { name: "Other",       icon: "", cats: null }
    ]

    function groupOf(app) {
        const cats = app.categories ?? [];
        for (let i = 1; i < groups.length - 1; i++)
            if (groups[i].cats.some(c => cats.includes(c))) return i;
        return groups.length - 1;
    }

    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .slice()
        .sort((a, b) => a.name.localeCompare(b.name))

    // Count per group, for the sidebar (and to hide empty ones).
    readonly property var counts: {
        const c = groups.map(() => 0);
        c[0] = apps.length;
        for (const a of apps) c[groupOf(a)]++;
        return c;
    }
    readonly property var shownGroups: groups.map((g, i) => i).filter(i => counts[i] > 0)

    function score(app, q) {
        const name = app.name.toLowerCase();
        if (q === "") return 1;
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
    readonly property int groupIndex: shownGroups[Math.min(category, shownGroups.length - 1)] ?? 0

    readonly property var results: {
        let list = apps;
        if (groupIndex !== 0) list = list.filter(a => groupOf(a) === groupIndex);
        if (query === "") return list;
        return list.map(a => ({ app: a, s: score(a, query) }))
            .filter(r => r.s > 0)
            .sort((a, b) => b.s - a.s || a.app.name.localeCompare(b.app.name))
            .map(r => r.app);
    }

    function setCategory(i) {
        category = (i + shownGroups.length) % shownGroups.length;
        selected = 0;
    }
    function moveSel(step) {
        if (results.length === 0) return;
        selected = Math.max(0, Math.min(results.length - 1, selected + step));
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    function launch(app) {
        if (!app) return;
        app.execute();
        open = false;
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
    }

    MouseArea { anchors.fill: parent; onClicked: root.open = false }

    Panel {
        id: panel
        x: (root.width - implicitWidth) / 2
        y: root.height * 0.18
        title: "launcher"
        badge: root.results.length + " / " + root.apps.length + " apps"
        padding: 10

        MouseArea { width: 760; height: 470 }   // keep clicks inside

        RowLayout {
            width: 760
            height: 470
            spacing: 10

            // Categories.
            ColumnLayout {
                Layout.preferredWidth: 180
                Layout.fillHeight: true
                spacing: 2
                Heading { text: "category" }
                Repeater {
                    model: root.shownGroups
                    delegate: Rectangle {
                        id: cat
                        required property int modelData
                        required property int index
                        readonly property bool current: index === root.category
                        Layout.fillWidth: true
                        implicitHeight: 28
                        color: current ? Theme.accent : catMa.containsMouse ? Theme.alpha(Theme.foreground, 0.12) : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8
                            Icon { text: root.groups[cat.modelData].icon; size: 15; color: cat.current ? Theme.background : Theme.accent }
                            Label {
                                text: root.groups[cat.modelData].name
                                color: cat.current ? Theme.background : Theme.foreground
                                font.bold: cat.current
                                Layout.fillWidth: true
                            }
                            Label {
                                text: root.counts[cat.modelData]
                                color: cat.current ? Theme.background : Theme.muted
                                font.pixelSize: Theme.fontSize - 3
                            }
                        }
                        MouseArea { id: catMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.setCategory(cat.index) }
                    }
                }
                Item { Layout.fillHeight: true }
                Label {
                    text: "←→ category  ↑↓ app\n⏎ launch  esc close"
                    color: Theme.muted
                    font.pixelSize: Theme.fontSize - 4
                }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: Theme.alpha(Theme.accent, 0.4) }

            // Search and apps.
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                TextField {
                    id: search
                    navigable: false
                    placeholder: "search " + root.groups[root.groupIndex].name.toLowerCase() + "…"
                    input.onTextChanged: root.selected = 0
                    input.Keys.onPressed: e => {
                        switch (e.key) {
                        case Qt.Key_Escape:
                            if (search.text !== "") search.text = ""; else root.open = false;
                            break;
                        case Qt.Key_Down: root.moveSel(1); break;
                        case Qt.Key_Up: root.moveSel(-1); break;
                        case Qt.Key_PageDown: root.moveSel(8); break;
                        case Qt.Key_PageUp: root.moveSel(-8); break;
                        case Qt.Key_Tab: root.setCategory(root.category + 1); break;
                        case Qt.Key_Backtab: root.setCategory(root.category - 1); break;
                        case Qt.Key_Left:
                            if (search.text !== "") return;
                            root.setCategory(root.category - 1); break;
                        case Qt.Key_Right:
                            if (search.text !== "") return;
                            root.setCategory(root.category + 1); break;
                        case Qt.Key_Return: case Qt.Key_Enter:
                            root.launch(root.results[root.selected]); break;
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
                    model: root.results
                    currentIndex: root.selected
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.selected
                        width: list.width
                        height: 44
                        color: current ? Theme.foreground : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 10
                            spacing: 10
                            Text {
                                text: row.current ? "▶" : " "
                                color: Theme.background
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                            IconImage {
                                implicitSize: 28
                                source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                            }
                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true
                                Label {
                                    text: row.modelData.name
                                    color: row.current ? Theme.background : Theme.foreground
                                    font.bold: row.current
                                    Layout.fillWidth: true
                                }
                                Label {
                                    visible: text !== ""
                                    text: row.modelData.genericName || row.modelData.comment
                                    color: row.current ? Theme.background : Theme.muted
                                    font.pixelSize: Theme.fontSize - 3
                                    Layout.fillWidth: true
                                }
                            }
                            Label {
                                // Category tag, useful while searching across all.
                                visible: root.groupIndex === 0
                                text: "[" + root.groups[root.groupOf(row.modelData)].name.toUpperCase() + "]"
                                color: row.current ? Theme.background : Theme.alpha(Theme.accent, 0.8)
                                font.pixelSize: Theme.fontSize - 4
                                font.letterSpacing: 1
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.selected = row.index
                            onClicked: root.launch(row.modelData)
                        }
                    }
                }

                Label {
                    visible: root.results.length === 0
                    text: "> NO MATCH"
                    color: Theme.muted
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
}

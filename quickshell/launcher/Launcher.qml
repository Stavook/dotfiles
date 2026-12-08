import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.widgets

// App launcher. Toggle with `qs ipc call launcher toggle` (SUPER+SPACE).
// Type to filter, arrows to move, Enter to launch, Escape to close.
PanelWindow {
    id: root
    property bool open: false
    property int selected: 0

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.alpha(Theme.darkerBg, 0.35)

    function toggle() {
        open = !open;
        if (open) { search.text = ""; selected = 0; search.input.forceActiveFocus(); }
    }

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

    readonly property var results: {
        const q = search.text.trim().toLowerCase();
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay)
            .map(a => ({ app: a, s: score(a, q) }))
            .filter(r => r.s > 0)
            .sort((a, b) => b.s - a.s || a.app.name.localeCompare(b.app.name))
            .slice(0, 8)
            .map(r => r.app);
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

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.22
        width: 560
        height: col.implicitHeight + 24
        radius: Theme.radius + 6
        color: Theme.alpha(Theme.background, 0.96)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.5)

        scale: root.open ? 1 : 0.96
        opacity: root.open ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }

        MouseArea { anchors.fill: parent }   // keep clicks inside from closing

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                spacing: 10
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Icon { text: ""; color: Theme.accent }
                TextField {
                    id: search
                    placeholder: "Search apps"
                    color: "transparent"
                    border.width: 0
                    input.onTextChanged: root.selected = 0
                    input.Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) root.open = false;
                        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.selected = Math.min(root.selected + 1, root.results.length - 1);
                        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.selected = Math.max(root.selected - 1, 0);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.launch(root.results[root.selected]);
                        else return;
                        e.accepted = true;
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.alpha(Theme.foreground, 0.08) }

            Repeater {
                model: root.results
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: Theme.radius
                    color: index === root.selected ? Theme.alpha(Theme.accent, 0.22) : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 12
                        IconImage {
                            implicitSize: 30
                            source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                        }
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            Label { text: row.modelData.name; Layout.fillWidth: true; font.bold: row.index === root.selected }
                            Label {
                                visible: text !== ""
                                text: row.modelData.genericName || row.modelData.comment
                                color: Theme.muted
                                font.pixelSize: Theme.fontSize - 3
                                Layout.fillWidth: true
                            }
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
                text: "No matches"
                color: Theme.muted
                Layout.alignment: Qt.AlignHCenter
                Layout.margins: 12
            }
        }
    }
}

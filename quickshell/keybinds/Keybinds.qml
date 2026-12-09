import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.widgets

// Keybind sheet (SUPER+F1, `qs ipc call keybinds toggle`). Read live from
// `hyprctl binds -j`, grouped by the "Group: text" descriptions set in
// hyprland.lua, so it never goes stale. Type to filter, Up/Down/PgUp/PgDn
// scroll, Escape clears the filter or closes.
PanelWindow {
    id: root
    property bool open: false
    property var binds: []

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open
    WlrLayershell.namespace: "quickshell-keybinds"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property CloseOnSwitch closer: CloseOnSwitch { active: root.open; onSwitched: root.open = false }
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.alpha(Theme.darkerBg, 0.55)

    function toggle() {
        open = !open;
        if (open) { filter.text = ""; reader.running = true; filter.input.forceActiveFocus(); scroller.contentY = 0; }
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void { root.toggle() }
    }

    readonly property var groupOrder: ["Shell", "Apps", "Windows", "Workspaces", "Media"]

    function mods(mask) {
        const names = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]];
        return names.filter(n => mask & n[0]).map(n => n[1]);
    }
    function keyName(k) {
        const map = { "mouse:272": "LMB drag", "mouse:273": "RMB drag", "mouse_down": "Scroll ↓", "mouse_up": "Scroll ↑",
                      "left": "←", "right": "→", "up": "↑", "down": "↓", "ESCAPE": "Esc", "SPACE": "Space",
                      "PAGE_UP": "PgUp", "PAGE_DOWN": "PgDn" };
        if (map[k]) return map[k];
        return k.startsWith("XF86") ? k.slice(4).replace(/([a-z])([A-Z])/g, "$1 $2") : k;
    }

    // Sections [{name, rows: [{keys: [..], text}]}]; "Go to 1..10" style rows
    // with the same modifiers are folded into one.
    readonly property var sections: {
        const q = filter.text.trim().toLowerCase();
        const groups = {};
        const folded = {};
        for (const b of binds) {
            const d = b.description || `Other: ${b.dispatcher}`;
            const i = d.indexOf(":");
            const group = i > 0 ? d.slice(0, i) : "Other";
            let text = i > 0 ? d.slice(i + 1).trim() : d;
            let keys = mods(b.modmask).concat([keyName(b.key)]);
            const m = text.match(/^(.*\D)\s(\d+)$/);
            if (m) {
                const id = group + "|" + m[1] + "|" + b.modmask;
                if (folded[id]) { folded[id].last = keyName(b.key); continue; }
                const row = { keys: [], text: m[1] + " 1–10", first: keyName(b.key), last: keyName(b.key), mask: b.modmask, fold: true };
                folded[id] = row;
                (groups[group] = groups[group] ?? []).push(row);
                continue;
            }
            (groups[group] = groups[group] ?? []).push({ keys: keys, text: text });
        }
        for (const id in folded) {
            const r = folded[id];
            r.keys = mods(r.mask).concat([r.first + "…" + r.last]);
        }
        const names = Object.keys(groups).sort((a, b) => {
            const ia = groupOrder.indexOf(a), ib = groupOrder.indexOf(b);
            return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
        });
        return names.map(n => ({
            name: n,
            rows: groups[n].filter(r => q === "" || r.text.toLowerCase().includes(q) || r.keys.join(" ").toLowerCase().includes(q) || n.toLowerCase().includes(q))
        })).filter(s => s.rows.length > 0);
    }

    Process {
        id: reader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.binds = JSON.parse(text); } catch (e) { console.warn("keybinds:", e); }
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.open = false }

    Panel {
        x: (root.width - implicitWidth) / 2
        y: Math.max(40, root.height * 0.10)
        padding: 12

        MouseArea { width: 1080; height: Math.min(root.height * 0.72, 640) }   // keep clicks inside

        ColumnLayout {
            width: 1080
            height: Math.min(root.height * 0.72, 640)
            spacing: 10

            TextField {
                id: filter
                navigable: false
                placeholder: "filter keybinds…"
                input.Keys.onPressed: e => {
                    switch (e.key) {
                    case Qt.Key_Escape:
                        if (filter.text !== "") filter.text = ""; else root.open = false;
                        break;
                    case Qt.Key_Down: scroller.flick(0, -800); break;
                    case Qt.Key_Up: scroller.flick(0, 800); break;
                    case Qt.Key_PageDown: scroller.contentY = Math.min(scroller.contentHeight - scroller.height, scroller.contentY + scroller.height * 0.8); break;
                    case Qt.Key_PageUp: scroller.contentY = Math.max(0, scroller.contentY - scroller.height * 0.8); break;
                    default: return;
                    }
                    e.accepted = true;
                }
            }

            Flickable {
                id: scroller
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: grid.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                GridLayout {
                    id: grid
                    width: scroller.width
                    columns: 2
                    columnSpacing: 18
                    rowSpacing: 12

                    Repeater {
                        model: root.sections
                        delegate: ColumnLayout {
                            id: sec
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: 2
                            Heading { text: sec.modelData.name }
                            Repeater {
                                model: sec.modelData.rows
                                delegate: RowLayout {
                                    id: r
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Repeater {
                                        model: r.modelData.keys
                                        delegate: Rectangle {
                                            required property string modelData
                                            implicitWidth: keyText.implicitWidth + 10
                                            implicitHeight: 24
                                            color: Theme.alpha(Theme.accent, 0.15)
                                            border.width: 1
                                            border.color: Theme.accent
                                            Text {
                                                id: keyText
                                                anchors.centerIn: parent
                                                text: parent.modelData
                                                color: Theme.accent
                                                font.family: Theme.font
                                                font.pixelSize: 14
                                                font.bold: true
                                            }
                                        }
                                    }
                                    Label {
                                        text: r.modelData.text
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 6
                                        font.pixelSize: Theme.fontSize - 2
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

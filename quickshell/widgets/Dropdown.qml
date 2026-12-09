import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// A menu that drops down under a bar item, in a Panel. It covers the screen
// below the bar (click outside to close) and takes the keyboard:
//   Up/Down (or Tab)  move between rows      Enter    activate
//   Left/Right        adjust (sliders)       Delete   remove (notifications)
//   Escape            close
// Rows opt in with `navigable: true` and get `kbFocus`, `activate()`, and
// optionally `adjust(step)` / `remove()`. `keyHandler(event)` runs first and
// returns true to take a key (the calendar uses it for months).
PanelWindow {
    id: popup
    required property Item anchorItem
    property string name: ""
    // Centre of the anchor item, in screen x, taken when the menu opens.
    property real anchorX: 0
    property bool open: false
    property var keyHandler: null
    property int cursor: 0
    // The keyboard marker stays hidden until a key is pressed, so a menu
    // opened with the mouse shows no focused row.
    property bool showCursor: false
    default property alias content: panel.content

    screen: anchorItem.QsWindow.window?.screen ?? null
    visible: open
    color: "transparent"
    WlrLayershell.namespace: "quickshell-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property CloseOnSwitch closer: CloseOnSwitch { active: popup.open; onSwitched: popup.open = false }
    // Respect the bar's zone, so the bar stays clickable while a menu is open.
    exclusionMode: ExclusionMode.Normal
    anchors { top: true; bottom: true; left: true; right: true }

    function toggle() { open = !open }

    Component.onCompleted: if (name !== "") Menus.register(name, popup)
    Component.onDestruction: Menus.unregister(popup)

    onOpenChanged: {
        if (open) {
            Menus.opened(popup);
            place();
            cursor = 0;
            showCursor = false;
            Qt.callLater(() => { keys.forceActiveFocus(); popup.focusCursor(); });
        } else {
            Menus.closed(popup);
        }
    }

    // Remember where the anchor is; the panel's x is a binding (below), so it
    // stays centred under it once its contents have been measured.
    function place() {
        anchorX = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
    }

    // Navigable rows in visual order.
    function rows() {
        const out = [];
        const walk = it => {
            for (const c of it.children) {
                if (!c.visible) continue;
                if (c.navigable === true) out.push(c);
                walk(c);
            }
        };
        walk(panel);
        return out;
    }

    function focusCursor() {
        const list = rows();
        if (list.length === 0) return;
        cursor = Math.max(0, Math.min(cursor, list.length - 1));
        for (let i = 0; i < list.length; i++) list[i].kbFocus = showCursor && i === cursor;
        const it = list[cursor];
        if (it.input) it.input.forceActiveFocus();
        else keys.forceActiveFocus();
    }

    function move(step) {
        const n = rows().length;
        if (n === 0) return;
        cursor = (cursor + step + n) % n;
        focusCursor();
    }

    // Rows appear and disappear (Wi-Fi lists, notifications): keep the marker right.
    Timer { interval: 300; running: popup.open; repeat: true; onTriggered: popup.focusCursorQuiet() }
    function focusCursorQuiet() {
        const list = rows();
        for (let i = 0; i < list.length; i++) list[i].kbFocus = showCursor && i === cursor;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: popup.open = false
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: e => {
            if (popup.keyHandler && popup.keyHandler(e)) { e.accepted = true; return; }
            const list = popup.rows();
            const it = list[popup.cursor];
            // First navigation key only reveals the marker on the first row.
            const nav = [Qt.Key_Down, Qt.Key_Up, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_J, Qt.Key_K,
                         Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_Left, Qt.Key_Right,
                         Qt.Key_H, Qt.Key_L, Qt.Key_Delete];
            if (!popup.showCursor && nav.includes(e.key)) {
                popup.showCursor = true;
                popup.focusCursor();
                e.accepted = true;
                return;
            }
            switch (e.key) {
            case Qt.Key_Escape: popup.open = false; break;
            case Qt.Key_Down: case Qt.Key_Tab: case Qt.Key_J: popup.move(1); break;
            case Qt.Key_Up: case Qt.Key_Backtab: case Qt.Key_K: popup.move(-1); break;
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                if (it && it.activate) it.activate();
                break;
            case Qt.Key_Left: case Qt.Key_H:
                if (it && it.adjust) it.adjust(-1); else return;
                break;
            case Qt.Key_Right: case Qt.Key_L:
                if (it && it.adjust) it.adjust(1); else return;
                break;
            case Qt.Key_Delete:
                if (it && it.remove) it.remove(); else return;
                break;
            default: return;
            }
            e.accepted = true;
        }

        // Keep clicks inside the panel from closing the menu.
        MouseArea { x: panel.x; y: panel.y; width: panel.implicitWidth; height: panel.implicitHeight }

        Panel {
            id: panel
            y: 4
            x: Math.max(6, Math.min(popup.anchorX - implicitWidth / 2, popup.width - implicitWidth - 6))
        }
    }
}

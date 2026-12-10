import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: popup
    required property Item anchorItem
    property string name: ""
    property real anchorX: 0
    property bool open: false
    property var keyHandler: null
    property int cursor: 0
    property bool showCursor: false
    default property alias content: panel.content

    screen: anchorItem.QsWindow.window?.screen ?? null
    visible: open
    color: "transparent"
    WlrLayershell.namespace: "quickshell-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property CloseOnSwitch closer: CloseOnSwitch { active: popup.open; onSwitched: popup.open = false }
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

    function place() {
        anchorX = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
    }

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
        if (it.input) {
            it.input.forceActiveFocus();
        } else {
            for (const r of list) if (r.input) r.input.focus = false;
            keys.forceActiveFocus();
        }
    }

    function move(step) {
        const n = rows().length;
        if (n === 0) return;
        cursor = (cursor + step + n) % n;
        focusCursor();
    }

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

        MouseArea { x: panel.x; y: panel.y; width: panel.implicitWidth; height: panel.implicitHeight }

        Panel {
            id: panel
            y: 4
            x: Math.max(6, Math.min(popup.anchorX - implicitWidth / 2, popup.width - implicitWidth - 6))
        }
    }
}

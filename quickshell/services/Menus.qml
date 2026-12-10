pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property var registry: []
    property var current: null

    function register(name, menu) {
        registry = registry.concat([{ name: name, menu: menu }]);
    }
    function unregister(menu) {
        registry = registry.filter(r => r.menu !== menu);
    }

    function opened(menu) {
        if (current && current !== menu) current.open = false;
        current = menu;
    }
    function closed(menu) {
        if (current === menu) current = null;
    }

    function find(name) {
        const all = registry.filter(r => r.name === name);
        const mon = Hyprland.focusedMonitor?.name;
        return (all.find(r => r.menu.screen?.name === mon) ?? all[0])?.menu ?? null;
    }

    function toggle(name) {
        const m = find(name);
        if (m) m.open = !m.open;
    }

    IpcHandler {
        target: "menu"
        function toggle(name: string): void { root.toggle(name) }
        function close(): void { if (root.current) root.current.open = false }
    }
}

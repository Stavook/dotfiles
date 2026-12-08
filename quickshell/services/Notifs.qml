pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The notification daemon. Every notification goes into `history`, which is
// saved to ~/.local/state/quickshell/notifications.json and so survives
// reboots. Do-not-disturb starts on (as mako did): popups are hidden but
// notifications are still collected.
Singleton {
    id: root

    property bool dnd: true
    property var history: []      // newest first: {id, app, summary, body, icon, time, urgency}
    property int unread: 0
    readonly property int maxHistory: 100
    // Live notifications shown as popups.
    property list<QtObject> popups: []

    function clear() {
        history = [];
        unread = 0;
        save();
    }

    function remove(id) {
        history = history.filter(n => n.id !== id);
        save();
    }

    function markRead() { unread = 0 }

    function save() {
        store.setText(JSON.stringify(history));
    }

    function dismissPopup(n) {
        popups = popups.filter(p => p !== n);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            const entry = {
                id: Date.now() + Math.random(),
                app: n.appName,
                summary: n.summary,
                body: n.body,
                icon: n.appIcon,
                image: n.image,
                time: Date.now(),
                urgency: n.urgency
            };
            root.history = [entry, ...root.history].slice(0, root.maxHistory);
            root.unread += 1;
            root.save();
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [...root.popups, n];
            n.closed.connect(() => root.dismissPopup(n));
        }
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/quickshell/notifications.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try { root.history = JSON.parse(text()); } catch (e) { root.history = []; }
        }
    }

    Process {
        running: true
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/quickshell"]
    }

    IpcHandler {
        target: "notifications"
        function toggleDnd(): void { root.dnd = !root.dnd }
        function clear(): void { root.clear() }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool dnd: true
    property var history: []
    property int unread: 0
    readonly property int maxHistory: 100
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

    function dismissApp(app) {
        for (const n of popups.filter(p => p.appName === app)) n.dismiss();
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

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.services
import qs.widgets

Scope {
    id: root
    property string wallpaper: ""
    property string error: ""
    property bool busy: false

    function lock() {
        if (sessionLock.locked) return;
        wallFinder.running = true;
        error = "";
        sessionLock.locked = true;
    }

    function tryUnlock(password) {
        if (busy || password === "") return;
        busy = true;
        error = "";
        pam.pending = password;
        pam.start();
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock() }
    }

    Process {
        id: wallFinder
        command: ["sh", "-c", "ls -t \"$HOME/.config/iris/theme/backgrounds/\"* 2>/dev/null | head -1"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.wallpaper = text.trim() }
    }

    PamContext {
        id: pam
        property string pending: ""
        onResponseRequiredChanged: {
            if (responseRequired) { respond(pending); pending = ""; }
        }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) sessionLock.locked = false;
            else root.error = "Wrong password";
        }
        onError: err => { root.busy = false; root.error = "Authentication error"; }
    }

    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            id: surface
            color: Theme.background

            LoginFace {
                anchors.fill: parent
                wallpaper: root.wallpaper
                user: Quickshell.env("USER")
                error: root.error
                busy: root.busy
                onSubmitted: password => root.tryUnlock(password)
                onEdited: root.error = ""
            }
        }
    }
}

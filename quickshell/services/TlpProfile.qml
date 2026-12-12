pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root
    readonly property var labels: ["Power saver", "Balanced", "Performance"]
    readonly property var values: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
    property bool available: false
    property int pending: -1
    readonly property int index: pending >= 0 ? pending : available ? values.indexOf(PowerProfiles.profile) : -1

    function set(i) {
        root.pending = i;
        apply.restart();
    }

    Timer {
        id: apply
        interval: 700
        onTriggered: {
            PowerProfiles.profile = root.values[root.pending];
            root.pending = -1;
        }
    }

    Process {
        command: ["sh", "-c", "command -v tlpctl"]
        running: true
        onExited: code => root.available = code === 0
    }
}

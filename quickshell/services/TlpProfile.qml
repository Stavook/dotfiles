pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Power profiles through tlp-pd's power-profiles D-Bus API: no password prompt,
// and the state is TLP's own, so it follows automatic AC/battery switches.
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

    // every switch runs a full tlp apply, so wait until the arrows stop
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

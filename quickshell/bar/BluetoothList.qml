import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.widgets

ColumnLayout {
    id: root
    property bool active: false
    property var adapter: null
    readonly property bool searching: adapter?.discovering ?? false
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var known: devices.filter(d => d.paired).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var found: searching ? devices.filter(d => !d.paired && d.deviceName !== "").slice(0, 8) : []
    property var pairing: null
    property var connecting: null
    property string failed: ""

    Layout.fillWidth: true
    spacing: 0

    onActiveChanged: {
        failed = "";
        if (!active && searching) adapter.discovering = false;
    }

    function iconFor(d) {
        const i = d.icon;
        return i.includes("headset") ? "\ue5bd" : i.includes("headphones") ? "\ue0f1" : i.startsWith("audio") ? "\ue166"
            : i.includes("mouse") ? "\ue28e" : i.includes("keyboard") ? "\ue284" : i.includes("gaming") ? "\ue0df"
            : i.startsWith("phone") ? "\ue163" : i.startsWith("computer") ? "\ue1cd" : "\ue05c";
    }

    function statusOf(d) {
        return d.pairing ? "PAIRING" : d.state === BluetoothDeviceState.Connecting ? "CONNECTING"
            : d.address === failed ? "FAILED" : !d.connected ? ""
            : d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "ON";
    }

    function open(d) {
        failed = "";
        connecting = d;
        d.connect();
    }

    function press(d) {
        if (d.pairing) {
            pairing = null;
            d.cancelPair();
        } else if (!d.paired) {
            failed = "";
            pairing = d;
            d.pair();
        } else if (d.connected || d.state === BluetoothDeviceState.Connecting) {
            connecting = null;
            d.disconnect();
        } else {
            open(d);
        }
    }

    Connections {
        target: root.pairing
        function onPairedChanged() {
            const d = root.pairing;
            if (!d.paired) return;
            root.pairing = null;
            d.trusted = true;
            root.open(d);
        }
        function onPairingChanged() { if (!root.pairing.pairing) pairCheck.restart() }
    }

    Timer {
        id: pairCheck
        interval: 500
        onTriggered: {
            if (!root.pairing || root.pairing.pairing) return;
            root.failed = root.pairing.address;
            root.pairing = null;
        }
    }

    Connections {
        target: root.connecting
        function onStateChanged() {
            const d = root.connecting;
            if (d.state === BluetoothDeviceState.Connecting) return;
            if (d.state === BluetoothDeviceState.Disconnected) root.failed = d.address;
            root.connecting = null;
        }
    }

    component Device: MenuRow {
        id: row
        required property var modelData
        function remove() { if (modelData.paired) modelData.forget() }
        icon: root.iconFor(modelData)
        text: modelData.name
        detail: root.statusOf(modelData)
        selected: modelData.connected
        onClicked: root.press(modelData)
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: row.remove() }
    }

    Repeater {
        model: ScriptModel { values: root.known }
        delegate: Device {}
    }

    Separator { visible: root.known.length > 0 }

    MenuRow {
        icon: "\ue1ba"
        text: root.searching ? "Searching" : "Add device"
        onClicked: root.adapter.discovering = !root.searching
    }

    Repeater {
        model: ScriptModel { values: root.found }
        delegate: Device {}
    }
}

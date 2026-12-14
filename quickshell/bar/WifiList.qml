import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.services
import qs.widgets

ColumnLayout {
    id: root
    property bool active: false
    property var device: null
    readonly property var current: device ? device.networks.values.find(n => n.connected) ?? null : null
    readonly property var others: device
        ? device.networks.values.filter(n => !n.connected && n.name !== "")
            .sort((a, b) => b.signalStrength - a.signalStrength).slice(0, 8)
        : []
    property var info: ({})

    Layout.fillWidth: true
    spacing: 0

    onActiveChanged: if (device) device.scannerEnabled = active
    onCurrentChanged: if (active) infoProc.running = true

    function strengthIcon(s) {
        return s > 0.66 ? "" : s > 0.33 ? "" : "";
    }

    Process {
        id: infoProc
        command: ["nmcli", "-t", "-f", "IN-USE,CHAN,FREQ,RATE,SECURITY", "dev", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.split("\n").find(l => l.startsWith("*"));
                if (!line) { root.info = {}; return; }
                const f = line.split(":");
                const mhz = parseInt(f[2]);
                root.info = {
                    chan: f[1],
                    band: mhz >= 5900 ? "6G" : mhz >= 4900 ? "5G" : "2.4G",
                    rate: (f[3] ?? "").replace(" Mbit/s", " Mb/s"),
                    sec: (f[4] ?? "").trim().split(" ").pop() || "open"
                };
            }
        }
    }

    Timer {
        interval: 5000
        running: root.active && root.current !== null
        repeat: true
        triggeredOnStart: true
        onTriggered: infoProc.running = true
    }

    GridLayout {
        visible: root.current !== null
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 0
        rowSpacing: 0
        Stat { key: "sig"; value: root.current ? Math.round(root.current.signalStrength * 100) + "%" : "" }
        Stat { key: "sec"; value: root.info.sec ?? "…" }
        Stat { key: "chan"; value: root.info.chan ? root.info.chan + " · " + root.info.band : "…" }
        Stat { key: "rate"; value: root.info.rate || "…" }
    }

    Separator { visible: root.current !== null && root.others.length > 0; Layout.topMargin: 6 }

    Repeater {
        model: root.others
        delegate: ColumnLayout {
            id: net
            required property var modelData
            property bool asking: false
            property bool usedPsk: false
            property string error: ""
            readonly property bool secured: modelData.security !== WifiSecurityType.Open
            readonly property bool busy: modelData.stateChanging || modelData.state === ConnectionState.Connecting
            Layout.fillWidth: true
            spacing: 0

            function start() {
                error = "";
                if (modelData.known || !secured) {
                    usedPsk = false;
                    modelData.connect();
                } else {
                    asking = !asking;
                }
            }

            Connections {
                target: net.modelData
                function onConnectionFailed(reason) {
                    if (net.usedPsk) {
                        net.modelData.forget();
                        net.usedPsk = false;
                    }
                    net.error = reason === ConnectionFailReason.NoSecrets ? "wrong password" : "failed";
                    net.asking = net.secured && reason === ConnectionFailReason.NoSecrets;
                }
            }

            Rectangle {
                id: row
                property bool navigable: true
                property bool kbFocus: false
                readonly property bool lit: kbFocus || ma.containsMouse
                readonly property color fg: lit ? Theme.background : Theme.foreground
                function activate() { net.start() }
                function remove() { if (net.modelData.known) net.modelData.forget() }

                Layout.fillWidth: true
                implicitHeight: 30
                color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Icon { text: root.strengthIcon(net.modelData.signalStrength); size: Theme.textSize; color: row.fg; Layout.preferredWidth: 20 }
                    Label { text: net.modelData.name; color: row.fg; font.pixelSize: Theme.textSize; Layout.fillWidth: true }
                    Label {
                        text: net.busy ? "CONNECTING" : net.error !== "" ? net.error.toUpperCase()
                            : net.modelData.known ? "SAVED" : net.secured ? "" : "OPEN"
                        visible: text !== ""
                        color: row.lit ? Theme.background : net.error !== "" ? Theme.red : Theme.muted
                        font.pixelSize: Theme.labelSize
                        font.letterSpacing: 1
                    }
                    Icon { visible: net.secured && !net.modelData.known && !net.busy && net.error === ""; text: ""; size: Theme.textSize - 2; color: row.lit ? Theme.background : Theme.muted }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: m => m.button === Qt.RightButton ? row.remove() : net.start()
                }
            }

            TextField {
                visible: net.asking
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.topMargin: 4
                Layout.bottomMargin: 6
                placeholder: "Password"
                echo: TextInput.Password
                onAccepted: t => {
                    if (t === "") return;
                    net.error = "";
                    net.usedPsk = true;
                    net.asking = false;
                    net.modelData.connectWithPsk(t);
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? true

    readonly property var others: sinks.filter(n => n !== sink)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream && n.audio)
    readonly property var apps: {
        const out = [];
        for (const n of streams) {
            const name = n.properties["application.name"] || n.description || n.name;
            const found = out.find(a => a.name === name);
            if (found) found.nodes.push(n);
            else out.push({ name: name, nodes: [n] });
        }
        return out.sort((a, b) => a.name.localeCompare(b.name));
    }

    readonly property string appNames: apps.map(a => a.name).join("\n")

    function nameOf(n) {
        if (!n) return "No output";
        const nick = n.nickname && !sinks.some(o => o !== n && o.nickname === n.nickname) ? n.nickname : "";
        return (nick || n.description || n.name).replace(/ Wireless$/, "");
    }

    PwObjectTracker { objects: [root.sink, root.source, ...root.streams] }

    icon: muted ? "" : volume > 0.66 ? "" : volume > 0.33 ? "" : ""
    onClicked: m => {
        if (m.button === Qt.RightButton && sink) sink.audio.muted = !sink.audio.muted;
        else menu.toggle();
    }
    onScrolled: s => {
        if (sink) sink.audio.volume = Math.max(0, Math.min(1, volume - s * 0.05));
    }

    Dropdown {
        id: menu
        anchorItem: root
        name: "audio"
        TextMetrics { id: valueMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "muted" }

        component Level: Meter {
            id: strip
            property var nodes: []
            readonly property var audio: nodes[0]?.audio ?? null
            function change(v) {
                const to = Math.max(0, Math.min(1, v));
                for (const n of nodes) if (n?.audio) n.audio.volume = to;
            }
            level: audio?.volume ?? 0
            dim: audio?.muted ?? false
            value: dim ? "muted" : Math.round(strip.level * 100) + "%"
            valueWidth: valueMetrics.advanceWidth
            onMoved: v => change(v)
            onAdjusted: d => change(strip.level + d * 0.05)
            onActivated: {
                const to = !dim;
                for (const n of nodes) if (n?.audio) n.audio.muted = to;
            }
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue166"
                title: root.nameOf(root.sink)
                Toggle { checked: !root.muted; onToggled: c => { if (root.sink) root.sink.audio.muted = !c } }
            }
            Separator { Layout.topMargin: 10 }
            Level { key: "vol"; nodes: [root.sink] }
            Level { key: "mic"; visible: root.source !== null; nodes: [root.source] }
            Separator { visible: root.appNames !== ""; Layout.topMargin: 6 }
            Repeater {
                model: root.appNames === "" ? [] : root.appNames.split("\n")
                delegate: Level {
                    required property string modelData
                    key: modelData
                    nodes: root.apps.find(a => a.name === modelData)?.nodes ?? []
                }
            }
            Separator { visible: root.others.length > 0; Layout.topMargin: 6 }
            Repeater {
                model: root.others
                delegate: MenuRow {
                    required property var modelData
                    icon: "\ue166"
                    iconSize: Theme.textSize
                    text: root.nameOf(modelData)
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
}

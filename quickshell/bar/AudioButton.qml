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
    readonly property bool headphones: (sink?.description ?? "").toLowerCase().match(/headphone|headset/) !== null
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? true

    function nameOf(n) { return n ? n.description || n.nickname || n.name : "no output" }

    PwObjectTracker { objects: [root.sink, root.source] }

    icon: muted ? "" : headphones ? "" : volume > 0.66 ? "" : volume > 0.33 ? "" : ""
    tint: muted ? Theme.red : (sink?.name ?? "").startsWith("bluez") ? Theme.orange : Theme.foreground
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
        TextMetrics { id: pctMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "100%" }

        component Level: SettingRow {
            id: level
            required property var node
            readonly property real volume: node?.audio?.volume ?? 0
            readonly property bool off: node?.audio?.muted ?? false
            function change(v) { if (node?.audio) node.audio.volume = Math.max(0, Math.min(1, v)) }
            value: Math.round(volume * 100) + "%"
            valueWidth: pctMetrics.advanceWidth
            onAdjusted: d => change(volume + d * 0.05)
            onActivated: if (node?.audio) node.audio.muted = !off
            Slider {
                value: level.volume
                cells: 15
                navigable: false
                implicitHeight: 14
                fill: level.lit ? Theme.background : level.off ? Theme.muted : Theme.accent
                track: level.lit ? Theme.alpha(Theme.background, 0.3) : Theme.alpha(Theme.foreground, 0.12)
                onMoved: v => level.change(v)
            }
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: root.headphones ? "\ue0f1" : "\ue166"
                title: root.nameOf(root.sink)
                Toggle { checked: !root.muted; onToggled: c => { if (root.sink) root.sink.audio.muted = !c } }
            }
            Separator { Layout.topMargin: 10 }
            Level { node: root.sink; icon: root.muted ? "\ue1ac" : "\ue1ab" }
            Level { visible: root.source !== null; node: root.source; icon: root.micMuted ? "\ue119" : "\ue118" }
            Separator { visible: root.sinks.length > 1 }
            Repeater {
                model: root.sinks.length > 1 ? root.sinks : []
                delegate: MenuRow {
                    required property var modelData
                    icon: (modelData.description ?? "").toLowerCase().match(/headphone|headset/) ? "" : ""
                    text: root.nameOf(modelData)
                    selected: modelData === root.sink
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
}

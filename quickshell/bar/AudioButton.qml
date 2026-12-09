import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.widgets

// Volume icon; scroll changes volume, click opens output devices and a slider.
BarButton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool headphones: (sink?.description ?? "").toLowerCase().match(/headphone|headset/) !== null
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    // Default input, controlled from the menu (the mic has no bar item).
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? true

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
        ColumnLayout {
            width: 280
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                spacing: 10
                BarButton {
                    inMenu: true
                    icon: root.muted ? "" : ""
                    onClicked: if (root.sink) root.sink.audio.muted = !root.muted
                }
                Slider {
                    value: root.volume
                    onMoved: v => { if (root.sink) root.sink.audio.volume = v }
                }
                Label { text: Math.round(root.volume * 100) + "%"; color: Theme.dimFg; Layout.preferredWidth: 44 }
            }
            MenuRow {
                visible: root.source !== null
                icon: root.micMuted ? "" : ""
                text: "Microphone"
                detail: root.micMuted ? "off" : "on"
                tint: root.micMuted ? Theme.red : Theme.foreground
                onClicked: if (root.source) root.source.audio.muted = !root.micMuted
            }
            Separator {}
            Repeater {
                model: root.sinks
                delegate: MenuRow {
                    required property var modelData
                    icon: (modelData.description ?? "").toLowerCase().match(/headphone|headset/) ? "" : ""
                    text: modelData.description || modelData.nickname || modelData.name
                    selected: modelData === root.sink
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
}

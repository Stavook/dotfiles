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

    PwObjectTracker { objects: [root.sink] }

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
        title: "sound"
        badge: root.muted ? "muted" : Math.round(root.volume * 100) + "%"
        ColumnLayout {
            width: 330
            spacing: 2
            Heading { text: "volume" }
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
            Heading { text: "output" }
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

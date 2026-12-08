import QtQuick
import Quickshell.Services.Pipewire
import qs.services
import qs.widgets

BarButton {
    id: root
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool muted: source?.audio?.muted ?? true
    PwObjectTracker { objects: [root.source] }
    icon: muted ? "" : ""
    tint: muted ? Theme.muted : Theme.foreground
    onClicked: if (source) source.audio.muted = !muted
}

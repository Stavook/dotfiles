import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.services
import qs.widgets

Island {
    id: root
    readonly property var player: Mpris.players.values.find(p =>
        p.identity.toLowerCase() === "spotify" || p.dbusName.toLowerCase().includes("spotify")) ?? null
    visible: player !== null && player.trackTitle !== ""

    readonly property int target: Theme.menuWidth + 20 + Theme.border * 2 + Theme.shadow

    readonly property real length: player?.lengthSupported ? player.length : 0
    property real seekTo: -1
    readonly property real position: seekTo >= 0 ? seekTo : Math.min(length, player?.position ?? 0)

    function time(s) {
        const t = Math.max(0, Math.floor(s)), h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60;
        const sec = String(t % 60).padStart(2, "0");
        return h > 0 ? `${h}:${String(m).padStart(2, "0")}:${sec}` : `${m}:${sec}`;
    }
    function seek(s) {
        if (!player?.canSeek) return;
        seekTo = Math.max(0, Math.min(length - 1, s));
        seekTimer.restart();
    }

    Connections {
        target: root.player
        function onTrackTitleChanged() { seekTimer.stop(); root.seekTo = -1; }
    }

    TextMetrics {
        id: glyph
        font.family: Theme.iconFont
        font.pixelSize: btn.iconSize
        text: btn.icon
    }

    TextMetrics {
        id: space
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        text: " "
    }

    TextMetrics {
        id: title
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        elide: Text.ElideRight
        elideWidth: root.target - btn.hpad * 2 - glyph.advanceWidth - space.advanceWidth
        text: !root.player ? "" : root.player.trackArtist ? `${root.player.trackTitle} - ${root.player.trackArtist}` : root.player.trackTitle
    }

    BarButton {
        id: btn
        icon: root.player?.isPlaying ? "\ue12e" : "\ue13c"
        tint: root.player?.isPlaying ? Theme.foreground : Theme.red
        hpad: 10
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        text: title.elidedText
        Layout.preferredWidth: title.elidedText !== title.text ? root.target : -1
        onClicked: m => {
            if (m.button === Qt.RightButton) root.player.next();
            else if (m.button === Qt.MiddleButton) card.toggle();
            else root.player.togglePlaying();
        }
    }

    Dropdown {
        id: card
        anchorItem: btn
        name: "media"
        onOpenChanged: root.seekTo = -1

        Timer {
            interval: 500
            repeat: true
            triggeredOnStart: true
            running: card.open && root.player !== null
            onTriggered: root.player.positionChanged()
        }
        Timer {
            id: seekTimer
            interval: 200
            onTriggered: {
                if (root.player?.canSeek && root.seekTo >= 0) root.player.position = root.seekTo;
                root.seekTo = -1;
            }
        }
        TextMetrics { id: timeMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: root.time(root.length) }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue55a"
                title: root.player?.trackTitle ?? ""
            }
            Separator { Layout.topMargin: 10 }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.bottomMargin: 12
                spacing: 12
                Rectangle {
                    Layout.preferredWidth: 96
                    Layout.preferredHeight: 96
                    color: Theme.surface
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Label { text: root.player?.trackArtist ?? ""; font.pixelSize: Theme.textSize; Layout.fillWidth: true }
                    Label { text: root.player?.trackAlbum ?? ""; color: Theme.muted; font.pixelSize: Theme.textSize; Layout.fillWidth: true }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        spacing: 8
                        BarButton { inMenu: true; icon: "\ue15f"; onClicked: root.player.previous() }
                        BarButton { inMenu: true; icon: root.player?.isPlaying ? "\ue12e" : "\ue13c"; onClicked: root.player.togglePlaying() }
                        BarButton { inMenu: true; icon: "\ue160"; onClicked: root.player.next() }
                    }
                }
            }
            RowLayout {
                visible: root.length > 0
                Layout.fillWidth: true
                Layout.bottomMargin: 12
                spacing: 10
                Label { text: root.time(root.position); font.pixelSize: Theme.textSize; Layout.preferredWidth: Math.ceil(timeMetrics.advanceWidth) }
                Slider {
                    value: root.length > 0 ? root.position / root.length : 0
                    implicitHeight: 14
                    onMoved: v => root.seek(v * root.length)
                    function adjust(step) { root.seek(root.position + step * 5) }
                }
                Label { text: root.time(root.length); color: Theme.muted; font.pixelSize: Theme.textSize }
            }
            Visualizer { active: card.open }
        }
    }
}

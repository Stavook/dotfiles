import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.services
import qs.widgets

// Spotify only (other players never show here). Click plays/pauses, right
// click skips, middle click opens a card with the cover and controls.
Island {
    id: root
    readonly property var player: Mpris.players.values.find(p =>
        p.identity.toLowerCase() === "spotify" || p.dbusName.toLowerCase().includes("spotify")) ?? null
    visible: player !== null && player.trackTitle !== ""

    BarButton {
        id: btn
        icon: root.player?.isPlaying ? "" : ""
        // Paused turns the whole module red, as in the old waybar.
        tint: root.player?.isPlaying ? Theme.foreground : Theme.red
        hpad: 10
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        Layout.minimumWidth: 220
        text: {
            if (!root.player) return "";
            const full = root.player.trackArtist ? `${root.player.trackTitle} - ${root.player.trackArtist}` : root.player.trackTitle;
            return full.length > 40 ? full.slice(0, 40) + "…" : full;
        }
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
        title: "now playing"
        badge: root.player?.isPlaying ? "▶ play" : "‖ pause"
        RowLayout {
            spacing: 14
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
                Layout.preferredWidth: 240
                Label { text: root.player?.trackTitle ?? ""; font.bold: true; Layout.fillWidth: true }
                Label { text: root.player?.trackArtist ?? ""; color: Theme.dimFg; Layout.fillWidth: true }
                Label { text: root.player?.trackAlbum ?? ""; color: Theme.muted; font.pixelSize: Theme.fontSize - 2; Layout.fillWidth: true }
                RowLayout {
                    Layout.topMargin: 6
                    BarButton { inMenu: true; icon: ""; onClicked: root.player.previous() }
                    BarButton { inMenu: true; icon: root.player?.isPlaying ? "" : ""; iconSize: 20; onClicked: root.player.togglePlaying() }
                    BarButton { inMenu: true; icon: ""; onClicked: root.player.next() }
                }
            }
        }
    }
}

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
        ColumnLayout {
            width: Theme.menuWidth
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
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
                    Layout.fillWidth: true
                    Label { text: root.player?.trackTitle ?? ""; font.bold: true; Layout.fillWidth: true }
                    Label { text: root.player?.trackArtist ?? ""; color: Theme.dimFg; Layout.fillWidth: true }
                    Label { text: root.player?.trackAlbum ?? ""; color: Theme.muted; font.pixelSize: Theme.fontSize - 2; Layout.fillWidth: true }
                    RowLayout {
                        Layout.topMargin: 6
                        BarButton { inMenu: true; icon: "\ue15f"; onClicked: root.player.previous() }
                        BarButton { inMenu: true; icon: root.player?.isPlaying ? "\ue12e" : "\ue13c"; iconSize: 20; onClicked: root.player.togglePlaying() }
                        BarButton { inMenu: true; icon: "\ue160"; onClicked: root.player.next() }
                    }
                }
            }
            Visualizer { active: card.open }
        }
    }
}

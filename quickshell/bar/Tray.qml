import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

// System tray. Left click activates, right click opens the app's menu.
RowLayout {
    id: root
    required property var barWindow
    spacing: 2
    // 6px on each side and 16px icons, as the old waybar tray.
    Layout.leftMargin: 6
    Layout.rightMargin: 6

    Repeater {
        model: SystemTray.items
        delegate: Item {
            id: slot
            required property SystemTrayItem modelData
            implicitWidth: 16
            implicitHeight: Theme.barHeight
            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                // Spotify's own tray icon is broken, use its launcher icon.
                source: slot.modelData.id === "spotify-client"
                    ? "file:///usr/share/icons/hicolor/22x22/apps/spotify-launcher.png"
                    : slot.modelData.icon
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: m => {
                    const item = slot.modelData;
                    if (m.button === Qt.MiddleButton) item.secondaryActivate();
                    else if (m.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu) {
                            const p = slot.mapToItem(root.barWindow.contentItem, 0, slot.height + 6);
                            item.display(root.barWindow, p.x, p.y);
                        }
                    } else item.activate();
                }
                onWheel: w => slot.modelData.scroll(w.angleDelta.y, false)
            }
        }
    }
}

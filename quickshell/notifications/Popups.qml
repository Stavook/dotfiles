import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.services
import qs.widgets

// Live notifications, stacked under the bar on the focused monitor. They
// expire after 5 s (critical ones stay). Click runs the default action.
PanelWindow {
    id: root
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifs.popups.length > 0

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 10; right: 10 }
    implicitWidth: 400
    implicitHeight: column.implicitHeight
    color: "transparent"

    ColumnLayout {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups
            delegate: Rectangle {
                id: popup
                required property var modelData
                readonly property var n: modelData
                Layout.fillWidth: true
                implicitHeight: inner.implicitHeight + 8 + Theme.titleHeight
                readonly property color tone: n.urgency === NotificationUrgency.Critical ? Theme.red
                            : n.urgency === NotificationUrgency.Low ? Theme.muted : Theme.accent
                color: Theme.alpha(Theme.background, 0.97)
                border.width: Theme.border
                border.color: tone

                // Hard shadow.
                Rectangle {
                    x: Theme.shadow; y: Theme.shadow; z: -2
                    width: parent.width; height: parent.height
                    color: Theme.alpha(popup.tone, 0.30)
                }

                opacity: 0
                x: 40
                Component.onCompleted: { opacity = 1; x = 0; }
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

                Timer {
                    running: popup.n.urgency !== NotificationUrgency.Critical && !hover.containsMouse
                    interval: popup.n.expireTimeout > 0 ? popup.n.expireTimeout : 5000
                    onTriggered: popup.n.expire()
                }

                // Title strip with the app name.
                Rectangle {
                    x: Theme.border; y: Theme.border
                    width: parent.width - Theme.border * 2
                    height: Theme.titleHeight
                    color: popup.tone
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "▚ " + (popup.n.appName || "notification").toUpperCase()
                        color: Theme.background
                        font.family: Theme.font; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "[X]"
                        color: Theme.background
                        font.family: Theme.font; font.pixelSize: 11; font.bold: true
                    }
                }

                ColumnLayout {
                    id: inner
                    anchors.fill: parent
                    anchors.margins: 4
                    anchors.topMargin: 4 + Theme.titleHeight
                    spacing: 0

                    NotificationCard {
                        Layout.fillWidth: true
                        live: true
                        entry: ({
                            app: popup.n.appName, summary: popup.n.summary, body: popup.n.body,
                            icon: popup.n.appIcon, image: popup.n.image, urgency: popup.n.urgency, time: Date.now()
                        })
                        onClose: popup.n.dismiss()
                    }

                    RowLayout {
                        visible: popup.n.actions.length > 0
                        Layout.fillWidth: true
                        Layout.margins: 8
                        Layout.topMargin: 0
                        spacing: 6
                        Repeater {
                            model: popup.n.actions
                            delegate: MenuRow {
                                required property var modelData
                                text: modelData.text
                                implicitHeight: 28
                                navigable: false
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.3)
                                onClicked: modelData.invoke()
                            }
                        }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    z: -1
                    onClicked: m => {
                        if (m.button === Qt.LeftButton) {
                            const def = popup.n.actions.find(a => a.identifier === "default");
                            if (def) def.invoke();
                        }
                        popup.n.dismiss();
                    }
                }
            }
        }
    }
}

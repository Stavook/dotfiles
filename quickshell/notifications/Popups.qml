import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.services
import qs.widgets

PanelWindow {
    id: root
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifs.popups.length > 0

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 10; right: 10 }
    implicitWidth: Theme.menuWidth + 20 + Theme.border * 2 + Theme.shadow
    implicitHeight: column.implicitHeight + Theme.shadow
    color: "transparent"

    ColumnLayout {
        id: column
        width: parent.width - Theme.shadow
        spacing: 10

        Repeater {
            model: Notifs.popups
            delegate: Rectangle {
                id: popup
                required property var modelData
                readonly property var n: modelData
                function close() {
                    if (n.appName === "Timer") Timers.stopAlarm();
                    n.dismiss();
                }
                Layout.fillWidth: true
                implicitHeight: inner.implicitHeight + 20 + Theme.border * 2
                readonly property color tone: n.urgency === NotificationUrgency.Critical ? Theme.red
                            : n.urgency === NotificationUrgency.Low ? Theme.muted : Theme.accent
                color: Theme.alpha(Theme.background, 0.97)
                border.width: Theme.border
                border.color: Theme.alpha(tone, 0.7)

                Rectangle {
                    x: Theme.shadow; y: Theme.shadow; z: -2
                    width: parent.width; height: parent.height
                    color: Theme.alpha(Theme.darkerBg, 0.7)
                }

                opacity: 0
                x: 40
                Component.onCompleted: { opacity = 1; x = 0; }
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

                Timer {
                    running: !hover.containsMouse
                    interval: popup.n.urgency === NotificationUrgency.Critical ? 10000
                            : popup.n.expireTimeout > 0 ? popup.n.expireTimeout : 5000
                    onTriggered: popup.n.expire()
                }

                ColumnLayout {
                    id: inner
                    anchors.fill: parent
                    anchors.margins: 10 + Theme.border
                    spacing: 0

                    Label {
                        text: popup.n.summary || popup.n.appName
                        textFormat: Text.PlainText
                        color: popup.n.urgency === NotificationUrgency.Critical ? Theme.red : Theme.foreground
                        font.pixelSize: Theme.titleSize
                        font.bold: true
                        Layout.fillWidth: true
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        Layout.preferredHeight: 26
                    }
                    Separator { visible: bodyLabel.visible; Layout.topMargin: 10; Layout.bottomMargin: 8 }
                    Label {
                        id: bodyLabel
                        visible: text !== ""
                        text: popup.n.body
                        textFormat: Text.StyledText
                        font.pixelSize: Theme.textSize
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        Layout.fillWidth: true
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                    }

                    RowLayout {
                        visible: popup.n.actions.length > 0
                        Layout.fillWidth: true
                        Layout.topMargin: 10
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
                        popup.close();
                    }
                }
            }
        }
    }
}

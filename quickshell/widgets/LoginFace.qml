import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.services

Item {
    id: root

    property string wallpaper: ""
    property string user: ""
    property string error: ""
    property bool busy: false
    property Item below: null

    signal submitted(string password)
    signal edited()
    signal cancelled()

    function focusField() { pass.forceActiveFocus(); }

    onErrorChanged: if (error) shakeAnim.start()

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    Image {
        id: wall
        anchors.fill: parent
        source: root.wallpaper ? "file://" + root.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        brightness: -0.35
    }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    ColumnLayout {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -60
        spacing: 6

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.pixelSize: 120
            font.bold: true
            color: Theme.foreground
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
            font.pixelSize: 18
            color: Theme.dimFg
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 40
            text: root.user
            font.pixelSize: 16
            color: Theme.dimFg
        }

        Rectangle {
            id: field
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            implicitWidth: 280
            implicitHeight: 40
            color: Theme.alpha(Theme.background, 0.9)
            border.width: Theme.border
            border.color: root.error ? Theme.red : root.busy ? Theme.orange : Theme.accent

            property real shake: 0
            transform: Translate { x: field.shake }
            SequentialAnimation {
                id: shakeAnim
                loops: 2
                NumberAnimation { target: field; property: "shake"; to: 10; duration: 50 }
                NumberAnimation { target: field; property: "shake"; to: -10; duration: 100 }
                NumberAnimation { target: field; property: "shake"; to: 0; duration: 50 }
            }

            TextInput {
                id: pass
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password
                passwordCharacter: "■"
                color: Theme.foreground
                font.family: Theme.font
                font.pixelSize: 18
                focus: true
                enabled: !root.busy
                KeyNavigation.tab: root.below
                KeyNavigation.down: root.below
                Component.onCompleted: forceActiveFocus()
                onEnabledChanged: if (enabled) forceActiveFocus()
                onTextChanged: if (text !== "") root.edited()
                onAccepted: { const password = text; text = ""; root.submitted(password); }
                Keys.onEscapePressed: { if (text === "") root.cancelled(); text = ""; }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    visible: pass.text === ""
                    text: root.busy ? "checking…" : "password"
                    color: Theme.muted
                    font: pass.font
                }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.error
            color: Theme.red
            opacity: root.error ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.anim } }
        }
    }
}

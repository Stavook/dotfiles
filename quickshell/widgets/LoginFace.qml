import QtQuick
import Quickshell
import qs.services

Item {
    id: root

    property string wallpaper: ""
    property string user: ""
    property var users: []
    property var actions: []
    property string error: ""
    property bool busy: false
    property bool granted: false

    property bool open: false
    property real progress: 0
    property int shown: 0
    property bool holding: false
    property bool blink: true
    property bool pointed: false
    readonly property bool typing: pass.activeFocus
    readonly property bool powered: open && (pointed || actionRow.held)
    readonly property date now: clock.date

    readonly property int figure: Math.round(Math.min(height * 0.36, width * 0.4))
    readonly property int digitHeight: Math.round(figure * 0.73)
    readonly property int rise: Math.round(figure * 0.11)
    readonly property int small: Math.round(figure * 0.075)
    readonly property int span: Math.round(zeros.tightBoundingRect.width)
    readonly property int edge: Math.round((width - span) / 2)
    readonly property int hourY: Math.round((height - digitHeight * 2 - rise * 2 - small * 0.73) / 2)
    readonly property int minuteY: hourY + digitHeight + rise
    readonly property int dateY: Math.round(minuteY + digitHeight + rise - small * 0.29)
    readonly property int block: Math.round(figure * 0.06)
    readonly property int perRow: Math.max(2, Math.floor((span + block * 0.4) / (block * 1.4)))
    readonly property real pitch: (span - block) / (perRow - 1)

    signal submitted(string password)
    signal edited()
    signal cancelled()
    signal chose(string user)
    signal ran(var command)

    function slide(delay) {
        const t = Math.max(0, Math.min(1, progress * 1.5 - delay));
        return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
    }
    function leaving(rest, tall, delay) { return Math.round(rest - slide(delay) * (rest + tall + 40)); }
    function arriving(rest, delay) { return Math.round(height + (rest - height) * slide(delay)); }
    function focusField() { pass.forceActiveFocus(); }
    function close() {
        pass.text = "";
        pointed = false;
        open = false;
        edited();
        focusField();
    }
    function step(by) {
        if (users.length < 2 || busy) return;
        pass.text = "";
        chose(users[(users.indexOf(user) + by + users.length) % users.length]);
    }

    onOpenChanged: {
        travel.to = open ? 1 : 0;
        travel.restart();
    }
    onErrorChanged: {
        if (!error) return;
        shake.restart();
        idle.restart();
    }
    onBusyChanged: {
        if (busy || granted) return;
        holding = false;
        shown = 0;
        focusField();
    }

    NumberAnimation { id: travel; target: root; property: "progress"; duration: 700 }
    Timer { id: idle; interval: 30000; running: root.open && !root.busy; onTriggered: root.close() }
    Timer { id: pulse; interval: 530; running: root.open; repeat: true; onTriggered: root.blink = !root.blink }
    Timer { id: still; interval: 3000; onTriggered: root.pointed = false }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    TextMetrics { id: zeros; text: "00"; font.family: Theme.font; font.pixelSize: root.figure; font.bold: true }

    TextInput {
        id: pass
        width: 1
        height: 1
        opacity: 0
        echoMode: TextInput.Password
        focus: true
        enabled: !root.busy && !root.granted
        KeyNavigation.tab: root.open ? actionRow.first : null
        KeyNavigation.down: root.open ? actionRow.first : null
        Component.onCompleted: forceActiveFocus()
        onTextChanged: {
            if (text !== "") root.edited();
            if (root.holding) return;
            root.shown = text.length;
            root.blink = true;
            pulse.restart();
        }
        onAccepted: {
            if (text === "") return;
            const password = text;
            root.holding = true;
            text = "";
            root.submitted(password);
        }
        Keys.onPressed: e => {
            idle.restart();
            if (e.key === Qt.Key_Escape) {
                if (text !== "") text = "";
                else if (root.open) root.close();
                else root.cancelled();
                e.accepted = true;
            } else if (!root.open) {
                root.open = true;
                e.accepted = [Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Left, Qt.Key_Right].includes(e.key);
            } else if (e.key === Qt.Key_Left || e.key === Qt.Key_Right) {
                root.step(e.key === Qt.Key_Left ? -1 : 1);
                e.accepted = true;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }
    Image {
        anchors.fill: parent
        source: root.wallpaper ? "file://" + root.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
    }

    MouseArea {
        property point before
        anchors.fill: parent
        hoverEnabled: true
        onPressed: { root.open = true; root.focusField(); }
        onEntered: before = Qt.point(mouseX, mouseY)
        onPositionChanged: {
            const moved = before.x !== mouseX || before.y !== mouseY;
            before = Qt.point(mouseX, mouseY);
            if (!root.open || !moved) return;
            root.pointed = true;
            still.restart();
            idle.restart();
        }
    }

    component Figure: Item {
        id: digits
        property string text: ""
        property color color: Theme.foreground
        width: root.width
        height: root.digitHeight
        visible: root.progress < 1
        Repeater {
            model: [Math.max(3, Math.round(root.figure * 0.025)), 0]
            Text {
                required property int modelData
                x: Math.round((digits.width - width) / 2) + modelData
                y: digits.height - baselineOffset + modelData
                text: digits.text
                font: zeros.font
                color: modelData > 0 ? Theme.background : digits.color
            }
        }
    }

    Figure {
        y: root.leaving(root.hourY, height, 0)
        text: Qt.formatDateTime(root.now, "HH")
    }
    Figure {
        y: root.leaving(root.minuteY, height, 0.12)
        text: Qt.formatDateTime(root.now, "mm")
        color: Theme.accent
    }
    ShadowText {
        x: root.edge - inkLeft
        y: root.leaving(root.dateY, height, 0.24)
        visible: root.progress < 1
        size: root.small
        text: Qt.formatDateTime(root.now, "ddd")
    }
    ShadowText {
        x: root.edge + root.span - width + inkRight
        y: root.leaving(root.dateY, height, 0.24)
        visible: root.progress < 1
        size: root.small
        text: Qt.formatDateTime(root.now, "d MMM")
    }

    Item {
        id: prompt
        property real nudge: 0
        x: root.edge + nudge
        y: root.arriving(Math.round((root.height - height) / 2), 0.4)
        width: root.span
        height: hint.lineHeight
        visible: root.progress > 0
        opacity: root.granted ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 300 } }

        SequentialAnimation {
            id: shake
            loops: 2
            NumberAnimation { target: prompt; property: "nudge"; to: 12; duration: 50 }
            NumberAnimation { target: prompt; property: "nudge"; to: -12; duration: 100 }
            NumberAnimation { target: prompt; property: "nudge"; to: 0; duration: 50 }
        }

        Row {
            y: -height - root.block
            visible: root.users.length > 1
            spacing: Math.round(root.small * 0.5)
            Repeater {
                model: ["‹", root.user, "›"]
                ShadowText {
                    id: part
                    required property string modelData
                    required property int index
                    text: modelData
                    size: root.small
                    color: index === 1 ? Theme.foreground : Theme.accent
                    MouseArea {
                        anchors.fill: parent
                        enabled: part.index !== 1
                        onClicked: { root.step(part.index - 1); root.focusField(); }
                    }
                }
            }
        }

        Repeater {
            model: root.shown
            Item {
                required property int index
                x: Math.round(index % root.perRow * root.pitch)
                y: Math.round((prompt.height - root.block) / 2 + Math.floor(index / root.perRow) * root.pitch)
                width: root.block
                height: root.block
                Rectangle {
                    x: 2
                    y: 2
                    width: parent.width
                    height: parent.height
                    color: Theme.background
                }
                Rectangle {
                    anchors.fill: parent
                    color: root.busy ? Theme.accent : Theme.foreground
                }
            }
        }

        Item {
            id: cursor
            x: Math.round(root.shown % root.perRow * root.pitch)
            y: Math.round((prompt.height - height) / 2 + Math.floor(root.shown / root.perRow) * root.pitch)
            width: Math.max(3, Math.round(root.block * 0.16))
            height: Math.round(root.block * 1.3)
            visible: root.typing && root.blink
            Rectangle {
                x: 2
                y: 2
                width: parent.width
                height: parent.height
                color: Theme.background
            }
            Rectangle {
                anchors.fill: parent
                color: Theme.accent
            }
        }

        ShadowText {
            id: hint
            readonly property int lineHeight: Math.round(size * 1.32)
            x: cursor.width + Math.round(root.block * 0.5)
            visible: root.shown === 0
            size: root.small
            text: root.error || "Password"
            wrapWidth: root.width - root.edge - x - 40
            color: root.error ? Theme.red : Theme.foreground
        }
    }

    LoginActions {
        id: actionRow
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        actions: root.actions
        shown: root.powered
        opacity: root.powered && !root.granted ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        onRan: command => root.ran(command)
        onLeave: root.focusField()
    }
}

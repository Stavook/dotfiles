import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: row
    property string icon: ""
    property string text: ""
    property string value: ""
    property string detail: ""
    property color tint: Theme.foreground
    property bool navigable: true
    property bool kbFocus: false
    property var options: []
    property int current: -1
    property real valueWidth: 0
    property real detailWidth: 0
    readonly property bool stepper: options.length > 0
    default property alias extra: extraRow.data
    readonly property bool lit: navigable && (kbFocus || rowMouse.containsMouse)
    readonly property color fg: lit ? Theme.background : tint
    readonly property color soft: lit ? Theme.background : Theme.dimFg
    signal picked(int index)
    signal adjusted(int step)
    signal activated()

    function pick(i) {
        if (i >= 0 && i < options.length && i !== current) row.picked(i);
    }
    function adjust(d) {
        if (stepper) pick(Math.max(0, Math.min(options.length - 1, current + d)));
        else row.adjusted(d);
    }
    function activate() {
        if (stepper) pick((current + 1) % options.length);
        else row.activated();
    }

    Layout.fillWidth: true
    implicitHeight: 34
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: row.navigable
        onClicked: if (!row.stepper) row.activated()
        onWheel: w => row.adjust(w.angleDelta.y > 0 ? 1 : -1)
    }

    component Arrow: Item {
        id: arrow
        property string glyph: ""
        property int dir: 1
        readonly property bool usable: dir < 0 ? row.current > 0 : row.current < row.options.length - 1
        implicitWidth: 22
        implicitHeight: row.height
        Icon {
            anchors.centerIn: parent
            text: arrow.glyph
            size: 14
            color: row.lit ? Theme.background : arrowMouse.containsMouse && arrow.usable ? Theme.accent : Theme.muted
            opacity: arrow.usable ? 1 : 0.35
        }
        MouseArea {
            id: arrowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: arrow.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: row.adjust(arrow.dir)
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10
        Icon { text: row.icon; size: 18; color: row.fg; Layout.preferredWidth: 20 }
        Label { visible: row.text !== ""; text: row.text; color: row.fg; font.pixelSize: Theme.textSize; Layout.fillWidth: true }
        RowLayout { id: extraRow; visible: children.length > 0; spacing: 6; Layout.fillWidth: row.text === "" }
        RowLayout {
            spacing: 0
            Arrow { visible: row.stepper; glyph: ""; dir: -1 }
            Label {
                text: row.value
                font.pixelSize: Theme.textSize
                color: row.stepper ? row.fg : row.soft
                horizontalAlignment: row.stepper ? Text.AlignHCenter : Text.AlignRight
                Layout.preferredWidth: row.valueWidth > 0 ? row.valueWidth : implicitWidth
            }
            Arrow { visible: row.stepper; glyph: ""; dir: 1 }
        }
        Label {
            visible: row.detailWidth > 0
            text: row.detail
            font.pixelSize: Theme.textSize
            color: row.soft
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: row.detailWidth
        }
    }
}

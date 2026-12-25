import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: meter
    property string key: ""
    property string value: ""
    property real level: 0
    property bool dim: false
    property bool bar: true
    property bool interactive: true
    property real valueWidth: 0
    property alias cellColor: slider.cellColor
    property bool navigable: true
    property bool kbFocus: false
    readonly property bool lit: kbFocus || mouse.containsMouse
    signal moved(real level)
    signal adjusted(int step)
    signal activated()
    signal removed()
    function adjust(step) { meter.adjusted(step) }
    function activate() { meter.activated() }
    function remove() { meter.removed() }

    Layout.fillWidth: true
    implicitHeight: 34
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? meter.removed() : meter.activated()
        onWheel: w => { if (meter.interactive) meter.adjusted(w.angleDelta.y > 0 ? 1 : -1) }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 8
        Label {
            text: meter.key.toUpperCase()
            color: meter.lit ? Theme.background : Theme.muted
            font.pixelSize: Theme.labelSize
            font.letterSpacing: 1
            Layout.fillWidth: !meter.bar
            Layout.preferredWidth: meter.bar ? 86 : -1
        }
        Slider {
            id: slider
            visible: meter.bar
            scrollable: false
            value: meter.level
            cells: 12
            navigable: false
            interactive: meter.interactive
            implicitHeight: 14
            fill: meter.lit ? Theme.background : meter.dim ? Theme.muted : Theme.accent
            track: meter.lit ? Theme.alpha(Theme.background, 0.3) : Theme.alpha(Theme.foreground, 0.12)
            onMoved: v => meter.moved(v)
        }
        Label {
            text: meter.value
            color: meter.lit ? Theme.background : meter.dim ? Theme.muted : Theme.foreground
            font.pixelSize: Theme.textSize
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: Math.max(meter.valueWidth, implicitWidth)
        }
    }
}

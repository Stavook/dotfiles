import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: row
    property string icon: ""
    property string text: ""
    property string value: ""
    property color tint: Theme.foreground
    property bool navigable: true
    property bool kbFocus: false
    property bool stepper: false
    property var step: null
    default property alias extra: extraRow.data
    readonly property bool lit: navigable && (kbFocus || rowMouse.containsMouse)
    readonly property color fg: lit ? Theme.background : tint
    function activate() { if (step) step(1) }
    function adjust(d) { if (step) step(d) }

    Layout.fillWidth: true
    implicitHeight: 34
    color: lit ? Theme.alpha(Theme.foreground, 0.9) : "transparent"

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: row.navigable
        cursorShape: row.navigable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.activate()
        onWheel: w => row.adjust(w.angleDelta.y > 0 ? 1 : -1)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10
        Icon { text: row.icon; size: 18; color: row.fg; Layout.preferredWidth: 20 }
        Label { text: row.text; color: row.fg; Layout.fillWidth: true }
        RowLayout { id: extraRow; spacing: 6 }
        Icon { visible: row.stepper; text: ""; size: 14; color: row.lit ? Theme.background : Theme.muted }
        Label {
            text: row.value
            color: row.lit ? Theme.background : Theme.dimFg
            horizontalAlignment: Text.AlignHCenter
            Layout.preferredWidth: row.stepper ? 54 : implicitWidth
        }
        Icon { visible: row.stepper; text: ""; size: 14; color: row.lit ? Theme.background : Theme.muted }
    }
}

import QtQuick
import qs.services

// A Lucide glyph. Pass the codepoint as a string, e.g. "".
Text {
    property real size: 17
    font.family: Theme.iconFont
    font.pixelSize: size
    color: Theme.foreground
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    Behavior on color { ColorAnimation { duration: Theme.anim } }
}

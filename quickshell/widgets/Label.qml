import QtQuick
import qs.services

Text {
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    color: Theme.foreground
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    Behavior on color { ColorAnimation { duration: Theme.anim } }
}

import QtQuick
import QtQuick.Layouts
import qs.services

MenuRow {
    Layout.preferredWidth: Theme.menuWidth / 2
    implicitHeight: Theme.rowHeight
    function adjust(d) { Menus.current?.move(d) }
}

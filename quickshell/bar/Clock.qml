import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Time on the bar, as in the old waybar: click swaps in the date, hovering
// shows the calendar, scroll (or the arrow keys) changes its month.
BarButton {
    id: clock
    property bool showDate: false

    SystemClock { id: sys; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(sys.date, showDate ? "dd-MM-yyyy" : "HH:mm")
    hpad: 10
    Layout.leftMargin: 6
    Layout.rightMargin: 6

    onClicked: showDate = !showDate
    onScrolled: s => calView.offset += s

    Dropdown {
        id: cal
        anchorItem: clock
        hoverSource: clock
        Calendar { id: calView; now: sys.date }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Time on the bar. Click opens the calendar, right click swaps in the date,
// scroll (or the arrow keys) changes the calendar's month.
BarButton {
    id: clock
    property bool showDate: false

    SystemClock { id: sys; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(sys.date, showDate ? "dd-MM-yyyy" : "HH:mm")
    hpad: 10
    Layout.leftMargin: 6
    Layout.rightMargin: 6

    onClicked: m => {
        if (m.button === Qt.RightButton) showDate = !showDate;
        else cal.toggle();
    }
    onScrolled: s => calView.offset += s

    Dropdown {
        id: cal
        anchorItem: clock
        Calendar { id: calView; now: sys.date }
    }
}

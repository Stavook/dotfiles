import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Time on the bar. Click for the calendar; right click swaps in the date.
BarButton {
    id: clock
    property bool showDate: false

    SystemClock { id: sys; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(sys.date, showDate ? "ddd dd MMM" : "HH:mm")
    active: cal.open


    onClicked: m => {
        if (m.button === Qt.RightButton) showDate = !showDate;
        else cal.toggle();
    }

    Dropdown {
        id: cal
        anchorItem: clock
        Calendar { now: sys.date }
    }
}

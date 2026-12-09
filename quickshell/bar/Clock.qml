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
        name: "calendar"
        title: "calendar"
        badge: Qt.formatDateTime(sys.date, "HH:mm")
        // Left/Right change month, Backspace jumps to today.
        keyHandler: e => {
            if (e.key === Qt.Key_Left || e.key === Qt.Key_H) calView.offset--;
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) calView.offset++;
            else if (e.key === Qt.Key_Backspace || e.key === Qt.Key_T) calView.offset = 0;
            else return false;
            return true;
        }
        Calendar { id: calView; now: sys.date }
    }
}

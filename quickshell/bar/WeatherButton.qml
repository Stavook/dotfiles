import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    visible: Weather.ready
    icon: Weather.icon
    text: Weather.temp + "°"
    // Hover shows the details (the old tooltip), click refreshes.
    onClicked: Weather.refresh()

    Dropdown {
        id: card
        anchorItem: root
        hoverSource: root
        RowLayout {
            spacing: 16
            Icon { text: Weather.icon; size: 52; color: Theme.accent }
            ColumnLayout {
                spacing: 2
                Label { text: Weather.city; font.bold: true }
                Label { text: `${Weather.desc}, ${Weather.temp}°`; color: Theme.dimFg }
                Label { text: `Feels like ${Weather.feels}°  ·  ${Weather.high}° / ${Weather.low}°`; color: Theme.muted; font.pixelSize: Theme.fontSize - 2 }
                Label { text: `Humidity ${Weather.humidity}%  ·  Wind ${Weather.wind} km/h`; color: Theme.muted; font.pixelSize: Theme.fontSize - 2 }
            }
        }
    }
}

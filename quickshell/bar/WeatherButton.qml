import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    visible: Weather.ready
    icon: Weather.icon
    text: Weather.temp + "°"
    // Click shows the details and refreshes them.
    onClicked: card.toggle()

    Dropdown {
        id: card
        anchorItem: root
        name: "weather"
        title: "weather"
        badge: Weather.city
        onOpenChanged: if (open) Weather.refresh()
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

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    visible: Weather.ready
    icon: Weather.icon
    text: Weather.temp + "°"
    onClicked: card.toggle()

    Dropdown {
        id: card
        anchorItem: root
        name: "weather"
        onOpenChanged: if (open) Weather.refresh()
        RowLayout {
            width: Theme.menuWidth
            spacing: 16
            Icon { text: Weather.icon; size: 52; color: Theme.accent }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: Weather.city; font.bold: true; Layout.fillWidth: true }
                Label { text: `${Weather.desc}, ${Weather.temp}°`; color: Theme.dimFg; Layout.fillWidth: true }
                Label { text: `Feels like ${Weather.feels}°  ·  ${Weather.high}° / ${Weather.low}°`; color: Theme.muted; font.pixelSize: Theme.fontSize - 2; Layout.fillWidth: true }
                Label { text: `Humidity ${Weather.humidity}%  ·  Wind ${Weather.wind} km/h`; color: Theme.muted; font.pixelSize: Theme.fontSize - 2; Layout.fillWidth: true }
            }
        }
    }
}

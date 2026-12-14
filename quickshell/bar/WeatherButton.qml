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
        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: Weather.icon
                title: Weather.desc
                Label { text: Weather.temp + "°"; font.pixelSize: Theme.titleSize; font.bold: true }
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                Stat { Layout.columnSpan: 2; key: "loc"; value: Weather.city }
                Stat { key: "high"; value: Weather.high + "°" }
                Stat { key: "low"; value: Weather.low + "°" }
                Stat { key: "feel"; value: Weather.feels + "°" }
                Stat { key: "hum"; value: Weather.humidity + "%" }
                Stat { key: "wind"; value: Weather.wind + " km/h " + Weather.windDir }
                Stat { key: "rain"; value: Weather.rain + "%" }
                Stat { key: "rise"; value: Weather.sunrise }
                Stat { key: "set"; value: Weather.sunset }
            }
        }
    }
}

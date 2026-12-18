import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: ""
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "system"

        TextMetrics { id: stepMetrics; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "Performance" }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            SettingRow {
                visible: KeyboardLayout.layouts.length > 1
                icon: ""
                text: "Layout"
                options: KeyboardLayout.layouts
                current: KeyboardLayout.index
                value: KeyboardLayout.label
                valueWidth: stepMetrics.advanceWidth
                onPicked: i => KeyboardLayout.select(i)
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: "\ue284"
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "keyboard"
        onOpenChanged: if (open) InputOptions.refresh()

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue284"
                title: InputOptions.keyboard || "Keyboard"
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatStep {
                    key: "wait"
                    value: InputOptions.values.repeat_delay + " ms"
                    options: InputOptions.delays
                    current: InputOptions.delays.indexOf(InputOptions.values.repeat_delay)
                    onPicked: i => InputOptions.set("repeat_delay", InputOptions.delays[i])
                }
                StatStep {
                    key: "rep"
                    value: InputOptions.values.repeat_rate + "/s"
                    options: InputOptions.repeats
                    current: InputOptions.repeats.indexOf(InputOptions.values.repeat_rate)
                    onPicked: i => InputOptions.set("repeat_rate", InputOptions.repeats[i])
                }
                StatStep {
                    Layout.columnSpan: 2
                    key: "lang"
                    value: KeyboardLayout.name
                    options: KeyboardLayout.layouts
                    current: KeyboardLayout.index
                    onPicked: i => KeyboardLayout.select(i)
                }
            }
        }
    }
}

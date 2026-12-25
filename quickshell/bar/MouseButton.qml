import QtQuick
import QtQuick.Layouts
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: "\ue28e"
    onClicked: menu.toggle()

    Dropdown {
        id: menu
        anchorItem: root
        name: "mouse"
        onOpenChanged: if (open) { RazerMouse.refresh(); InputOptions.refresh(); }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: "\ue28e"
                title: RazerMouse.name || InputOptions.mouse || "Mouse"
                Icon { visible: RazerMouse.charging; text: "\ue054"; size: Theme.titleSize }
                Label { visible: RazerMouse.wireless; text: RazerMouse.battery + "%"; font.pixelSize: Theme.titleSize; font.bold: true }
            }
            Separator { Layout.topMargin: 10 }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatStep {
                    visible: RazerMouse.available
                    key: "dpi"
                    value: RazerMouse.dpi
                    options: RazerMouse.dpis
                    current: RazerMouse.dpis.indexOf(RazerMouse.dpi)
                    onPicked: i => RazerMouse.setDpi(i)
                }
                StatStep {
                    visible: RazerMouse.available
                    key: "hz"
                    value: RazerMouse.rate
                    options: RazerMouse.rates
                    current: RazerMouse.rates.indexOf(RazerMouse.rate)
                    onPicked: i => RazerMouse.setRate(i)
                }
                StatStep {
                    key: "sens"
                    value: InputOptions.signed(InputOptions.values.sensitivity)
                    options: InputOptions.sensitivities
                    current: InputOptions.sensitivity
                    onPicked: i => InputOptions.set("sensitivity", InputOptions.sensitivities[i])
                }
                StatStep {
                    key: "acc"
                    value: InputOptions.accel ? "on" : "off"
                    options: ["flat", "adaptive"]
                    current: InputOptions.accel ? 1 : 0
                    onPicked: i => InputOptions.set("accel_profile", options[i])
                }
            }
        }
    }
}

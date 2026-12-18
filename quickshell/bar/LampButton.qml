import QtQuick
import QtQuick.Layouts
import Lampo
import qs.lamp
import qs.services
import qs.widgets

BarButton {
    id: root
    icon: Lamp.connected && Lamp.on ? "\ue1c2" : "\ue208"
    onClicked: menu.toggle()
    onScrolled: s => { if (Lamp.connected && Lamp.on) LampMusic.setBright(LampMusic.bright - s * 5) }

    Dropdown {
        id: menu
        anchorItem: root
        name: "lamp"
        onOpenChanged: if (open) nameField.text = Qt.binding(() => Lamp.name)

        readonly property var sleeps: [0, 5, 10, 15, 30, 45, 60, 90, 120]
        readonly property var fades: [0, 300, 1000, 3000]

        TextMetrics { id: numbers; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: "6500K" }
        TextMetrics { id: steps; font.family: Theme.font; font.pixelSize: Theme.fontSize; text: "Candle" }

        component LampSlider: SettingRow {
            id: row
            property real position: 0
            property var cellColor: null
            signal moved(real position)
            valueWidth: numbers.advanceWidth
            Slider {
                value: row.position
                cells: 18
                navigable: false
                scrollable: false
                implicitHeight: 14
                cellColor: row.cellColor
                fill: row.lit ? Theme.background : Theme.accent
                track: row.lit ? Theme.alpha(Theme.background, 0.3) : Theme.alpha(Theme.foreground, 0.12)
                onMoved: v => row.moved(v)
            }
        }

        ColumnLayout {
            width: Theme.menuWidth
            spacing: 0

            MenuHeader {
                icon: root.icon
                iconColor: !Lamp.connected || !Lamp.on ? Theme.muted : Lamp.color
                title: !Lamp.connected ? "Offline" : Lamp.name || "Lamp"
                Toggle {
                    visible: Lamp.connected
                    checked: Lamp.on
                    onToggled: v => Lamp.setPower(v)
                }
            }

            ColumnLayout {
                visible: Lamp.connected
                spacing: 0

                Separator { Layout.topMargin: 10 }
                LampSlider {
                    icon: "\ue178"
                    value: LampMusic.bright + "%"
                    position: LampMusic.bright / 100
                    onMoved: v => LampMusic.setBright(v * 100)
                    onAdjusted: d => LampMusic.setBright(LampMusic.bright + d * 5)
                }
                LampSlider {
                    icon: "\ue1dd"
                    value: Lamp.hue + "°"
                    position: Lamp.hue / 359
                    cellColor: v => Lamp.tone(v * 359, 100)
                    onMoved: v => { LampMusic.release(); Lamp.setColor(v * 359, Lamp.sat || 100) }
                    onAdjusted: d => { LampMusic.release(); Lamp.setColor((Lamp.hue + d * 10 + 360) % 360, Lamp.sat || 100) }
                }
                LampSlider {
                    icon: "\ue0b4"
                    value: Lamp.sat + "%"
                    position: Lamp.sat / 100
                    cellColor: v => Lamp.tone(Lamp.hue, v * 100)
                    onMoved: v => { LampMusic.release(); Lamp.setColor(Lamp.hue, v * 100) }
                    onAdjusted: d => { LampMusic.release(); Lamp.setColor(Lamp.hue, Lamp.sat + d * 5) }
                }
                LampSlider {
                    icon: "\ue186"
                    value: Lamp.ct + "K"
                    position: (Lamp.ct - Lamp.minCt) / (Lamp.maxCt - Lamp.minCt)
                    cellColor: v => Lamp.kelvin(Lamp.minCt + v * (Lamp.maxCt - Lamp.minCt))
                    onMoved: v => { LampMusic.release(); Lamp.setCt(Math.round((Lamp.minCt + v * (Lamp.maxCt - Lamp.minCt)) / 100) * 100) }
                    onAdjusted: d => { LampMusic.release(); Lamp.setCt(Lamp.ct + d * 200) }
                }

                Separator {}
                Swatches {
                    colors: Saved.colors.map(c => c.ct ? Lamp.kelvin(c.ct) : Lamp.tone(c.hue, c.sat))
                    onPicked: i => { LampMusic.drop(); Lamp.setScene(Saved.colors[i]) }
                    onRemoved: i => Saved.remove(i)
                    onAdded: Saved.add()
                }
                MenuRow {
                    icon: "\ue2e7"
                    text: "Match theme"
                    onClicked: { LampMusic.release(); Lamp.setColor(Math.max(0, Theme.accent.hsvHue) * 360, Theme.accent.hsvSaturation * 100) }
                }

                Separator {}
                SettingRow {
                    visible: Cava.available
                    icon: "\ue55a"
                    text: "Music"
                    options: ["Off", "Slow", "Beat"]
                    current: LampMusic.mode
                    value: options[LampMusic.mode]
                    valueWidth: steps.advanceWidth
                    onPicked: i => LampMusic.set(i)
                }
                SettingRow {
                    icon: "\ue038"
                    text: "Flow"
                    options: Lamp.flows.map(f => f.name)
                    current: Lamp.flow
                    value: Lamp.flow < 0 ? "Other" : Lamp.flows[Lamp.flow].name
                    valueWidth: steps.advanceWidth
                    onPicked: i => { LampMusic.release(); Lamp.setFlow(i) }
                }
                SettingRow {
                    visible: Lamp.on
                    icon: "\ue1e0"
                    text: "Sleep"
                    options: menu.sleeps
                    current: { const i = menu.sleeps.findIndex(m => m >= Lamp.sleep); return i < 0 ? menu.sleeps.length - 1 : i; }
                    value: Lamp.sleep > 0 ? Lamp.sleep + "m" : "Off"
                    valueWidth: steps.advanceWidth
                    onPicked: i => Lamp.setSleep(menu.sleeps[i])
                }
                SettingRow {
                    icon: "\ue59c"
                    text: "Fade"
                    options: menu.fades
                    current: menu.fades.indexOf(Lamp.fade)
                    value: Lamp.fade > 0 ? Lamp.fade / 1000 + "s" : "Off"
                    valueWidth: steps.advanceWidth
                    onPicked: i => Lamp.fade = menu.fades[i]
                }

                Separator {}
                MenuRow {
                    visible: Lamp.on && !LampMusic.base
                    icon: "\ue14d"
                    text: "Save as default"
                    onClicked: { Lamp.saveDefault(); menu.open = false }
                }
                TextField {
                    id: nameField
                    Layout.topMargin: 6
                    persistent: true
                    placeholder: "Name"
                    text: Lamp.name
                    onAccepted: t => Lamp.setName(t.trim())
                }
            }
        }
    }
}

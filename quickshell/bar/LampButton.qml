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
        TextMetrics { id: numbers; font.family: Theme.font; font.pixelSize: Theme.textSize; text: "6500K" }

        component Level: Meter {
            visible: Lamp.connected
            valueWidth: numbers.advanceWidth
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

            Separator { visible: Lamp.connected; Layout.topMargin: 10 }
            Level {
                key: "brt"
                value: LampMusic.bright + "%"
                level: LampMusic.bright / 100
                onMoved: v => LampMusic.setBright(v * 100)
                onAdjusted: d => LampMusic.setBright(LampMusic.bright + d * 5)
            }
            Level {
                key: "temp"
                value: Lamp.ct + "K"
                dim: !Lamp.white
                level: (Lamp.ct - Lamp.minCt) / (Lamp.maxCt - Lamp.minCt)
                cellColor: v => Lamp.kelvin(Lamp.minCt + v * (Lamp.maxCt - Lamp.minCt))
                onMoved: v => { LampMusic.release(); Lamp.setCt(Math.round((Lamp.minCt + v * (Lamp.maxCt - Lamp.minCt)) / 100) * 100) }
                onAdjusted: d => { LampMusic.release(); Lamp.setCt(Lamp.ct + d * 200) }
            }
            Level {
                key: "hue"
                value: Lamp.hue + "°"
                dim: Lamp.white
                level: Lamp.hue / 359
                cellColor: v => Lamp.tone(v * 359, 100)
                onMoved: v => { LampMusic.release(); Lamp.setColor(v * 359, Lamp.sat || 100) }
                onAdjusted: d => { LampMusic.release(); Lamp.setColor((Lamp.hue + d * 10 + 360) % 360, Lamp.sat || 100) }
            }
            Level {
                key: "sat"
                value: Lamp.sat + "%"
                dim: Lamp.white
                level: Lamp.sat / 100
                cellColor: v => Lamp.tone(Lamp.hue, v * 100)
                onMoved: v => { LampMusic.release(); Lamp.setColor(Lamp.hue, v * 100) }
                onAdjusted: d => { LampMusic.release(); Lamp.setColor(Lamp.hue, Lamp.sat + d * 5) }
            }
            Separator { visible: Lamp.connected; Layout.topMargin: 6 }
            GridLayout {
                visible: Lamp.connected
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 0
                rowSpacing: 0
                StatStep {
                    visible: Cava.available
                    key: "sync"
                    value: options[LampMusic.mode]
                    options: ["off", "slow", "beat"]
                    current: LampMusic.mode
                    onPicked: i => LampMusic.set(i)
                }
                StatStep {
                    key: "flow"
                    value: Lamp.flow < 0 ? "other" : options[Lamp.flow]
                    options: Lamp.flows.map(f => f.name.toLowerCase())
                    current: Lamp.flow
                    onPicked: i => { LampMusic.release(); Lamp.setFlow(i) }
                }
                StatStep {
                    navigable: Lamp.on
                    key: "off"
                    value: Lamp.on && Lamp.sleep > 0 ? "in " + Lamp.sleep + "m" : "never"
                    options: menu.sleeps
                    current: { const i = menu.sleeps.findIndex(m => m >= Lamp.sleep); return i < 0 ? menu.sleeps.length - 1 : i; }
                    onPicked: i => Lamp.setSleep(menu.sleeps[i])
                }
                StatStep {
                    key: "fade"
                    value: Lamp.fade > 0 ? Lamp.fade / 1000 + "s" : "off"
                    options: menu.fades
                    current: menu.fades.indexOf(Lamp.fade)
                    onPicked: i => Lamp.fade = menu.fades[i]
                }
                Swatches {
                    Layout.columnSpan: 2
                    key: "pick"
                    colors: Saved.colors.map(c => c.ct ? Lamp.kelvin(c.ct) : Lamp.tone(c.hue, c.sat))
                    onPicked: i => { LampMusic.drop(); Lamp.setScene(Saved.colors[i]) }
                    onRemoved: i => Saved.remove(i)
                    onAdded: Saved.add()
                }
                StatField {
                    id: nameField
                    Layout.columnSpan: 2
                    key: "name"
                    persistent: true
                    placeholder: "Lamp"
                    text: Lamp.name
                    onAccepted: t => Lamp.setName(t.trim())
                }
                StatAction {
                    text: "Match theme"
                    onClicked: { LampMusic.release(); Lamp.setColor(Math.max(0, Theme.accent.hsvHue) * 360, Theme.accent.hsvSaturation * 100) }
                }
                StatAction {
                    visible: Lamp.on && !LampMusic.base
                    text: "Save default"
                    onClicked: { Lamp.saveDefault(); menu.open = false }
                }
            }
        }
    }
}

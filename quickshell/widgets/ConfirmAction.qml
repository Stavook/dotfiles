import QtQuick
import qs.services

StatAction {
    id: root
    property string label: ""
    property bool armed: false
    signal confirmed()

    text: armed ? label + "?" : label
    onClicked: {
        const sure = armed;
        armed = !sure;
        if (sure) confirmed();
    }
    onLitChanged: if (!lit) armed = false

    Connections {
        target: Menus
        function onCurrentChanged() { root.armed = false }
    }
}

import Quickshell
import qs.widgets

BarButton {
    icon: "\ue156"
    onClicked: Quickshell.execDetached(["localsend"])
}

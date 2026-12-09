import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

// A card that drops down under a bar item. Clicking anywhere else closes it.
PopupWindow {
    id: popup
    required property Item anchorItem
    property bool open: false
    default property alias content: body.data
    property int padding: 14

    anchor.item: anchorItem
    anchor.rect.x: 0
    anchor.rect.y: anchorItem.height + 6
    anchor.rect.width: anchorItem.width
    anchor.rect.height: 1
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    visible: open
    color: "transparent"
    implicitWidth: card.width
    implicitHeight: card.height

    function toggle() { open = !open }

    // Hover mode, like the old waybar tooltips: set to a BarButton and the card
    // opens while the mouse is on it or on the card itself.
    property var hoverSource: null
    readonly property bool hovered: cardHover.hovered
    Timer {
        id: hoverClose
        interval: 250
        onTriggered: if (!popup.hoverSource?.hovered && !popup.hovered) popup.open = false
    }
    Connections {
        target: popup.hoverSource
        enabled: popup.hoverSource !== null
        function onHoveredChanged() {
            if (popup.hoverSource.hovered) popup.open = true;
            else hoverClose.restart();
        }
    }
    onHoveredChanged: if (hoverSource && !hovered) hoverClose.restart()

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.visible
        onCleared: popup.open = false
    }

    Rectangle {
        id: card
        width: body.childrenRect.width + popup.padding * 2
        height: body.childrenRect.height + popup.padding * 2
        radius: Theme.radius + 4
        color: Theme.alpha(Theme.background, 0.95)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.45)

        opacity: popup.visible ? 1 : 0
        transform: Translate { y: popup.visible ? 0 : -8; Behavior on y { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }

        HoverHandler { id: cardHover }

        Item {
            id: body
            x: popup.padding
            y: popup.padding
            width: childrenRect.width
            height: childrenRect.height
            focus: true
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

FrameButton {
    id: icon

    required property SystemTrayItem trayItem
    signal menuVisibilityChanged(visible: bool)

    readonly property string title: trayItem?.title || trayItem?.id || "?"

    compact: true
    text: title.slice(0, 2)
    description: trayItem?.tooltipTitle || trayItem?.title || text
    image: trayItem ? trayItem.icon : ""
    checked: trayItem?.status === Status.NeedsAttention

    Component.onDestruction: menuVisibilityChanged(false)

    QsMenuAnchor {
        id: contextMenu
        menu: icon.trayItem?.menu ?? null
        anchor.item: icon
        onVisibleChanged: icon.menuVisibilityChanged(visible)
    }

    onClicked: {
        if (trayItem?.onlyMenu)
            contextMenu.open();
        else
            trayItem?.activate();
    }

    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        onTapped: (point, button) => {
            if (button === Qt.RightButton && icon.trayItem?.hasMenu)
                contextMenu.open();
            else if (button === Qt.MiddleButton)
                icon.trayItem?.secondaryActivate();
        }
    }

    WheelHandler {
        target: null
        onWheel: event => {
            const horizontal = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y);
            icon.trayItem?.scroll(horizontal ? event.angleDelta.x : event.angleDelta.y, horizontal);
        }
    }
}

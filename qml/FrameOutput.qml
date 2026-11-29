pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Wayland
import Limbus.Core
import "adapters"

Scope {
    id: output

    required property ShellScreen screen
    required property Standalone settings

    readonly property frameLayout metrics: FrameGeometry.layout(
        Qt.size(screen.width, screen.height), settings.thickness,
        settings.radius, settings.drawerDepth, settings.drawerLength)

    Reservation { screen: output.screen; thickness: output.metrics.thickness; edge: Qt.TopEdge }
    Reservation { screen: output.screen; thickness: output.metrics.thickness; edge: Qt.RightEdge }
    Reservation { screen: output.screen; thickness: output.metrics.thickness; edge: Qt.BottomEdge }
    Reservation { screen: output.screen; thickness: output.metrics.thickness; edge: Qt.LeftEdge }

    WlrLayershell {
        screen: output.screen
        anchors { top: true; right: true; bottom: true; left: true }
        visible: output.metrics.thickness > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        layer: WlrLayer.Top
        keyboardFocus: WlrKeyboardFocus.None
        namespace: output.settings.glass ? "limbus-glass" : "limbus-solid"

        mask: Region { id: inputMask }

        Instantiator {
            model: view.inputRects.length
            delegate: Region {
                id: band

                required property int index
                readonly property rect bounds: view.inputRects[band.index]

                x: bounds.x
                y: bounds.y
                width: bounds.width
                height: bounds.height
            }
            onObjectAdded: (index, object) => inputMask.regions.push(object)
        }

        FrameView {
            id: view

            anchors.fill: parent
            metrics: output.metrics
            fill: output.settings.fill
            foreground: output.settings.foreground
            accent: output.settings.accent
            muted: output.settings.muted
            outline: output.settings.outline
        }
    }
}

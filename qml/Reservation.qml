import QtQuick
import Quickshell
import Quickshell.Wayland

WlrLayershell {
    id: reservation

    required property int edge
    required property int thickness

    anchors {
        top: reservation.edge === Qt.TopEdge
        right: reservation.edge === Qt.RightEdge
        bottom: reservation.edge === Qt.BottomEdge
        left: reservation.edge === Qt.LeftEdge
    }

    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    visible: thickness > 0
    exclusiveZone: thickness
    mask: Region {}
    layer: WlrLayer.Bottom
    keyboardFocus: WlrKeyboardFocus.None
    namespace: "limbus-reservation"
}

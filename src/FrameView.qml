import QtQuick
import QtQuick.Shapes
import Limbus.Core

Item {
    id: frame

    required property frameLayout metrics
    required property color fill
    required property color foreground
    required property color accent
    required property color muted
    required property color outline

    readonly property alias hoverArea: hitArea
    readonly property string phase: reveal === 0 ? "collapsed"
        : reveal === 1 ? "expanded" : open ? "expanding" : "collapsing"

    property bool open: false
    property real reveal: open ? 1 : 0

    readonly property int edge: metrics.thickness
    readonly property int radius: metrics.radius
    readonly property real innerRight: width - edge
    readonly property real innerBottom: height - edge
    readonly property real tip: edge + (metrics.drawerDepth - edge) * reveal
    readonly property real startY: metrics.drawerTop
    readonly property real endY: startY + metrics.drawerLength
    readonly property real shoulder: metrics.shoulder

    Behavior on reveal {
        NumberAnimation {
            duration: 220
            easing.type: Easing.InOutCubic
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: frame.fill
            fillRule: ShapePath.OddEvenFill
            strokeColor: frame.outline
            strokeWidth: frame.outline.a > 0 ? 1 : -1

            startX: 0
            startY: 0
            PathLine { x: frame.width; y: 0 }
            PathLine { x: frame.width; y: frame.height }
            PathLine { x: 0; y: frame.height }
            PathLine { x: 0; y: 0 }

            PathMove { x: frame.edge; y: frame.edge + frame.radius }
            PathLine { x: frame.edge; y: frame.startY }
            PathCubic {
                control1X: frame.edge; control1Y: frame.startY + frame.shoulder / 2
                control2X: frame.tip; control2Y: frame.startY + frame.shoulder / 2
                x: frame.tip; y: frame.startY + frame.shoulder
            }
            PathLine { x: frame.tip; y: frame.endY - frame.shoulder }
            PathCubic {
                control1X: frame.tip; control1Y: frame.endY - frame.shoulder / 2
                control2X: frame.edge; control2Y: frame.endY - frame.shoulder / 2
                x: frame.edge; y: frame.endY
            }
            PathLine { x: frame.edge; y: frame.innerBottom - frame.radius }
            PathQuad { controlX: frame.edge; controlY: frame.innerBottom; x: frame.edge + frame.radius; y: frame.innerBottom }
            PathLine { x: frame.innerRight - frame.radius; y: frame.innerBottom }
            PathQuad { controlX: frame.innerRight; controlY: frame.innerBottom; x: frame.innerRight; y: frame.innerBottom - frame.radius }
            PathLine { x: frame.innerRight; y: frame.edge + frame.radius }
            PathQuad { controlX: frame.innerRight; controlY: frame.edge; x: frame.innerRight - frame.radius; y: frame.edge }
            PathLine { x: frame.edge + frame.radius; y: frame.edge }
            PathQuad { controlX: frame.edge; controlY: frame.edge; x: frame.edge; y: frame.edge + frame.radius }
        }
    }

    Item {
        id: hitArea

        x: 0
        y: frame.startY + frame.shoulder
        width: Math.floor(frame.tip)
        height: frame.metrics.drawerLength - 2 * frame.shoulder

        HoverHandler {
            id: hover

            enabled: hitArea.height > 0
            onHoveredChanged: {
                if (hovered && frame.phase === "collapsing")
                    frame.open = true;
            }
        }

        Timer {
            interval: 100
            running: hover.hovered && !frame.open
            onTriggered: frame.open = true
        }

        Timer {
            interval: 200
            running: !hover.hovered && frame.open
            onTriggered: frame.open = false
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(3, hitArea.width)
            height: Math.min(36, hitArea.height)
            radius: 1.5
            color: hover.hovered ? frame.accent : frame.muted
            opacity: 1 - frame.reveal
        }

        Text {
            anchors.centerIn: parent
            text: qsTr("Limbus")
            textFormat: Text.PlainText
            color: frame.foreground
            opacity: Math.min(1, Math.max(0, (hitArea.width - implicitWidth - 8) / 24))
            visible: opacity > 0 && height <= hitArea.height
        }
    }
}

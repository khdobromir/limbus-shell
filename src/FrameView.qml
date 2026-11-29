pragma ComponentBehavior: Bound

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

    readonly property list<rect> inputRects: metrics.inputRects(activeEdge, reveal)
    readonly property bool activeHovered: activeEdge !== -1 && activeEdge === hoveredEdge

    property int hoveredEdge: -1
    property int activeEdge: -1
    property bool open: false
    property real reveal: open ? 1 : 0

    onActiveHoveredChanged: {
        if (activeHovered && reveal > 0)
            open = true;
    }
    onRevealChanged: {
        if (reveal === 0 && !open)
            activeEdge = -1;
    }

    Behavior on reveal {
        NumberAnimation {
            duration: 220
            easing.type: Easing.InOutCubic
        }
    }

    Timer {
        interval: 100
        running: frame.hoveredEdge !== -1 && frame.activeEdge === -1
        onTriggered: {
            frame.activeEdge = frame.hoveredEdge;
            frame.open = true;
        }
    }

    Timer {
        interval: 200
        running: frame.open && !frame.activeHovered
        onTriggered: frame.open = false
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: frame.fill
            fillRule: ShapePath.OddEvenFill
            strokeColor: frame.outline
            strokeWidth: frame.outline.a > 0 ? 1 : -1

            PathSvg { path: frame.metrics.contour(frame.activeEdge, frame.reveal) }
        }
    }

    Repeater {
        model: 4

        Item {
            id: hitArea

            required property int index

            readonly property bool horizontal: index === FrameGeometry.Top || index === FrameGeometry.Bottom
            readonly property real reveal: index === frame.activeEdge ? frame.reveal : 0
            readonly property rect trigger: frame.metrics.drawerBounds(index, 0)
            readonly property rect bounds: frame.metrics.drawerBounds(index, reveal)

            x: bounds.x
            y: bounds.y
            width: bounds.width
            height: bounds.height

            HoverHandler {
                id: hover

                enabled: hitArea.width > 0 && hitArea.height > 0
                margin: 0
                onHoveredChanged: {
                    if (hovered)
                        frame.hoveredEdge = hitArea.index;
                    else if (frame.hoveredEdge === hitArea.index)
                        frame.hoveredEdge = -1;
                }
            }

            Rectangle {
                x: hitArea.trigger.x - hitArea.x + (hitArea.trigger.width - width) / 2
                y: hitArea.trigger.y - hitArea.y + (hitArea.trigger.height - height) / 2
                width: Math.min(hitArea.horizontal ? 36 : 3, hitArea.trigger.width)
                height: Math.min(hitArea.horizontal ? 3 : 36, hitArea.trigger.height)
                radius: 1.5
                color: hover.hovered ? frame.accent : frame.muted
                opacity: 1 - hitArea.reveal
            }

            Text {
                anchors.centerIn: parent
                text: qsTr("Limbus")
                textFormat: Text.PlainText
                color: frame.foreground
                opacity: hitArea.reveal
                visible: opacity > 0
                    && implicitWidth + 8 <= (hitArea.horizontal ? hitArea.trigger.width : hitArea.width)
                    && height + 8 <= (hitArea.horizontal ? hitArea.height : hitArea.trigger.height)
            }
        }
    }
}

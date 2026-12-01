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

    readonly property int collapsedThickness: view.metrics.thickness

    component DemoSection: FrameSection {
        id: demo

        required property string label

        content: Text {
            text: demo.label
            textFormat: Text.PlainText
            color: output.settings.foreground
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            visible: width >= implicitWidth + 8 && height >= implicitHeight + 8
        }
    }

    Reservation { screen: output.screen; thickness: output.collapsedThickness; edge: Qt.TopEdge }
    Reservation { screen: output.screen; thickness: output.collapsedThickness; edge: Qt.RightEdge }
    Reservation { screen: output.screen; thickness: output.collapsedThickness; edge: Qt.BottomEdge }
    Reservation { screen: output.screen; thickness: output.collapsedThickness; edge: Qt.LeftEdge }

    WlrLayershell {
        screen: output.screen
        anchors { top: true; right: true; bottom: true; left: true }
        visible: output.collapsedThickness > 0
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
            outputSize: Qt.size(output.screen.width, output.screen.height)
            thickness: output.settings.thickness
            radius: output.settings.radius
            expandDuration: output.settings.expandDuration
            collapseDuration: output.settings.collapseDuration
            activationDelay: output.settings.activationDelay
            collapseDelay: output.settings.collapseDelay
            fill: output.settings.fill
            accent: output.settings.accent
            muted: output.settings.muted
            outline: output.settings.outline

            sections: [
                DemoSection {
                    sectionId: "left"
                    label: qsTr("Left")
                    geometry: ({ edge: FrameGeometry.Left,
                        length: output.settings.drawerLength, depth: output.settings.drawerDepth })
                },
                DemoSection {
                    sectionId: "top-left"
                    label: qsTr("Top left")
                    geometry: ({ edge: FrameGeometry.Top, position: 0.35,
                        length: Math.round(output.settings.drawerLength * 0.9),
                        depth: Math.round(output.settings.drawerDepth * 0.65) })
                },
                DemoSection {
                    sectionId: "top-right"
                    label: qsTr("Top right")
                    geometry: ({ edge: FrameGeometry.Top, position: 0.65,
                        length: output.settings.drawerLength, depth: output.settings.drawerDepth })
                },
                DemoSection {
                    sectionId: "right"
                    label: qsTr("Right")
                    geometry: ({ edge: FrameGeometry.Right,
                        length: Math.round(output.settings.drawerLength * 0.8),
                        depth: Math.round(output.settings.drawerDepth * 0.8) })
                },
                DemoSection {
                    sectionId: "bottom"
                    label: qsTr("Bottom")
                    geometry: ({ edge: FrameGeometry.Bottom, position: 0.56,
                        length: output.settings.drawerLength,
                        depth: Math.round(output.settings.drawerDepth * 0.55) })
                }
            ]
        }
    }
}

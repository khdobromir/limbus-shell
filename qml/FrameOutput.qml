pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQml.Models
import Quickshell
import Quickshell.Wayland
import Limbus.Core
import "adapters"

Scope {
    id: output

    required property ShellScreen screen
    required property Standalone settings
    required property VisualStyle visualStyle

    readonly property int collapsedThickness: view.metrics.thickness

    component DemoSection: FrameSection {
        id: demo

        required property string label

        content: Item {
            Column {
                id: preview

                anchors.centerIn: parent
                spacing: output.visualStyle.spacing
                visible: parent.width >= implicitWidth + spacing && parent.height >= implicitHeight + spacing

                Text {
                    anchors.horizontalCenter: preview.horizontalCenter
                    text: demo.label
                    textFormat: Text.PlainText
                    font: output.visualStyle.textFont
                    color: output.visualStyle.foreground
                }

                Text {
                    anchors.horizontalCenter: preview.horizontalCenter
                    text: output.visualStyle.glass ? qsTr("Liquid Glass") : qsTr("Solid")
                    textFormat: Text.PlainText
                    font: output.visualStyle.textFont
                    color: output.visualStyle.muted
                }

                Basic.Button {
                    id: selection

                    anchors.horizontalCenter: preview.horizontalCenter
                    text: qsTr("Select")
                    font: output.visualStyle.textFont
                    checkable: true
                    hoverEnabled: true
                    padding: output.visualStyle.spacing
                    palette.buttonText: output.visualStyle.foreground
                    palette.brightText: output.visualStyle.foreground

                    background: Rectangle {
                        radius: output.visualStyle.componentRadius
                        color: selection.checked ? output.visualStyle.selected
                            : selection.hovered ? output.visualStyle.hover : output.visualStyle.surface
                        border.color: selection.checked || selection.hovered
                            ? output.visualStyle.accent : output.visualStyle.border
                    }
                }
            }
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
        namespace: output.visualStyle.glass ? "limbus-glass" : "limbus-solid"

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
            fill: output.visualStyle.fill
            accent: output.visualStyle.accent
            muted: output.visualStyle.muted
            outline: output.visualStyle.outline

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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Limbus.Core
import "adapters"

Scope {
    id: output

    required property ShellScreen screen
    required property Standalone settings
    required property VisualStyle visualStyle
    required property HyprlandState desktop
    required property bool mapSurfaces

    // Same order as Hyprland's monitor reservation array.
    readonly property list<int> reservation: [
        view.metrics.thickness(FrameGeometry.Left), view.metrics.thickness(FrameGeometry.Top),
        view.metrics.thickness(FrameGeometry.Right), view.metrics.thickness(FrameGeometry.Bottom)
    ]
    readonly property size outputSize: Qt.size(screen?.width ?? 0, screen?.height ?? 0)
    readonly property HyprlandMonitor monitor: desktop.monitorFor(screen)
    readonly property list<HyprlandWorkspace> workspaces: monitor
        ? desktop.workspaces.filter(workspace => workspace.monitor === monitor) : []
    readonly property HyprlandWorkspace activeWorkspace: monitor?.activeWorkspace ?? null
    readonly property HyprlandWorkspace specialWorkspace: desktop.specialWorkspace(monitor)
    readonly property HyprlandToplevel focusedWindow: monitor?.focused && desktop.focusedWindow?.monitor === monitor
        && (desktop.focusedWindow.workspace === activeWorkspace || desktop.focusedWindow.workspace === specialWorkspace)
        ? desktop.focusedWindow : null

    component OutputReservation: Reservation {
        screen: output.screen
        visible: output.mapSurfaces && thickness > 0
    }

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

    OutputReservation { edge: Qt.LeftEdge; thickness: output.reservation[0] }
    OutputReservation { edge: Qt.TopEdge; thickness: output.reservation[1] }
    OutputReservation { edge: Qt.RightEdge; thickness: output.reservation[2] }
    OutputReservation { edge: Qt.BottomEdge; thickness: output.reservation[3] }

    WlrLayershell {
        screen: output.screen
        visible: output.mapSurfaces && view.metrics.visible
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        layer: WlrLayer.Top
        keyboardFocus: WlrKeyboardFocus.None
        namespace: output.visualStyle.glass ? "limbus-glass" : "limbus-solid"

        anchors { top: true; right: true; bottom: true; left: true }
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
            outputSize: output.outputSize
            thickness: output.settings.thickness
            primaryWidth: output.settings.primaryWidth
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
                FrameSection {
                    sectionId: "workspaces"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Left, position: 0.42, shoulderFraction: 1 / 10,
                        activationLength: 216,
                        length: Math.round(Math.min(output.outputSize.height * 0.26, output.settings.drawerLength)),
                        depth: output.settings.drawerDepth })

                    collapsedContent: WorkspaceStrip {
                        desktop: output.desktop
                        visualStyle: output.visualStyle
                        workspaces: output.workspaces
                        activeWorkspace: output.activeWorkspace
                        focusedWindow: output.focusedWindow
                    }

                    content: WorkspaceDrawer {
                        desktop: output.desktop
                        visualStyle: output.visualStyle
                        workspaces: output.workspaces
                        activeWorkspace: output.activeWorkspace
                        specialWorkspace: output.specialWorkspace
                        primaryWidth: output.reservation[0]
                    }
                },
                DemoSection {
                    sectionId: "top-left"
                    label: qsTr("Top left")
                    geometry: ({ edge: FrameGeometry.Top, position: 0.34,
                        length: output.settings.drawerLength, depth: output.settings.drawerDepth })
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

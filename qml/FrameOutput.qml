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

    readonly property int collapsedThickness: view.metrics.thickness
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
        thickness: output.collapsedThickness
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

    OutputReservation { edge: Qt.TopEdge }
    OutputReservation { edge: Qt.RightEdge }
    OutputReservation { edge: Qt.BottomEdge }
    OutputReservation { edge: Qt.LeftEdge }

    WlrLayershell {
        screen: output.screen
        anchors { top: true; right: true; bottom: true; left: true }
        visible: output.mapSurfaces && output.collapsedThickness > 0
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
            outputSize: output.outputSize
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
                FrameSection {
                    sectionId: "top-left"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Top, position: 0.34, shoulderFraction: 1 / 6,
                        activationLength: 210,
                        length: Math.round(Math.min(output.outputSize.width * 0.34, output.settings.drawerLength * 1.35)),
                        depth: output.settings.drawerDepth })

                    collapsedContent: WorkspaceStrip {
                        desktop: output.desktop
                        visualStyle: output.visualStyle
                        workspaces: output.workspaces
                        activeWorkspace: output.activeWorkspace
                    }

                    content: WorkspaceDrawer {
                        desktop: output.desktop
                        visualStyle: output.visualStyle
                        workspaces: output.workspaces
                        activeWorkspace: output.activeWorkspace
                        specialWorkspace: output.specialWorkspace
                        collapsedThickness: output.collapsedThickness
                    }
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

        Text {
            readonly property rect trigger: view.metrics.activationBounds(1)
            readonly property rect nextTrigger: view.metrics.activationBounds(2)
            readonly property DesktopEntry application: output.desktop.desktopEntry(output.focusedWindow)

            x: trigger.x + trigger.width + output.visualStyle.spacing
            width: Math.max(0, Math.min(240, nextTrigger.x - x - output.visualStyle.spacing))
            height: output.collapsedThickness
            visible: trigger.width >= 30 && width >= 32 && height >= 8
            text: output.focusedWindow
                ? application?.name || output.desktop.windowName(output.focusedWindow, application)
                : output.activeWorkspace?.toplevels.values.length === 0 ? qsTr("Empty workspace") : ""
            textFormat: Text.PlainText
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            font.pixelSize: Math.min(11, Math.max(1, height - 2))
            color: output.focusedWindow ? output.visualStyle.foreground : output.visualStyle.muted
        }
    }
}

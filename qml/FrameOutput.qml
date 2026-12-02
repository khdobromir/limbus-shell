pragma ComponentBehavior: Bound

import QtQuick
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
    required property SystemState system
    required property MediaState media
    required property LauncherCatalog catalog

    signal launcherRequested()
    readonly property bool launcherOpen: view.explicitIndex === view.sections.indexOf(launcherSection)
        && view.explicitIndex !== -1
    readonly property rect launcherBounds: view.metrics.contentBounds(view.sections.indexOf(launcherSection), 1)
    readonly property bool launcherFits: mapSurfaces && launcherBounds.width >= 160 && launcherBounds.height >= 115

    onLauncherFitsChanged: {
        if (!launcherFits)
            closeLauncher();
    }

    function openLauncher(): bool {
        return launcherFits && view.openSection(launcherSection);
    }

    function closeLauncher(): bool {
        if (!launcherOpen)
            return false;
        view.closeSection();
        return true;
    }

    function openDashboard(page: string): void {
        dashboardPage = page;
        view.openSection(dashboardSection);
    }

    property string dashboardPage: "calendar"

    function toggleMedia(): void {
        if (view.explicitIndex === view.sections.indexOf(mediaSection))
            view.closeSection();
        else
            view.openSection(mediaSection);
    }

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
        keyboardFocus: output.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onWindowDestroyed: output.closeLauncher()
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
                    sectionId: "menu"
                    hoverOpens: false
                    geometry: ({ edge: FrameGeometry.Left, position: 0.10, length: 42, depth: 0,
                        shoulderFraction: 0.05, activationLength: 38 })
                    collapsedContent: FrameButton {
                        visualStyle: output.visualStyle
                        compact: true
                        text: "☰"
                        description: qsTr("Applications and windows")
                        onClicked: output.launcherRequested()
                    }
                },
                FrameSection {
                    sectionId: "workspaces"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Left, position: 0.34, shoulderFraction: 1 / 10,
                        activationLength: 216,
                        length: Math.round(Math.min(output.outputSize.height * 0.23, output.settings.drawerLength)),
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
                FrameSection {
                    id: dashboardSection

                    sectionId: "dashboard"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Left, position: 0.60, shoulderFraction: 0.05,
                        activationLength: 360,
                        length: Math.round(Math.min(output.outputSize.height * 0.36, output.settings.drawerLength)),
                        depth: output.settings.drawerDepth })

                    collapsedContent: Component {
                        Loader {
                            active: output.system !== null
                            sourceComponent: DashboardStrip {
                                system: output.system
                                media: output.media
                                desktop: output.desktop
                                visualStyle: output.visualStyle
                                onMediaRequested: output.toggleMedia()
                                onSelected: page => {
                                    output.dashboardPage = page;
                                    if (view.explicitIndex !== -1)
                                        view.closeSection();
                                    view.setTarget(view.sections.indexOf(dashboardSection));
                                }
                            }
                        }
                    }

                    content: Item {
                        Dashboard {
                            anchors {
                                fill: parent
                                leftMargin: output.reservation[0]
                            }
                            system: output.system
                            desktop: output.desktop
                            visualStyle: output.visualStyle
                            page: output.dashboardPage
                            pinned: view.explicitIndex === view.sections.indexOf(dashboardSection)
                            onDismissed: view.closeSection()
                            screenName: output.screen?.name ?? ""
                            screenDescription: output.monitor?.lastIpcObject.description ?? ""
                            internalScreen: /^(eDP|LVDS|DSI)-/.test(screenName)
                            screenSize: output.outputSize
                        }
                    }
                },
                FrameSection {
                    id: mediaSection

                    sectionId: "media"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Bottom, position: 0.52, shoulderFraction: 0.08,
                        length: Math.round(Math.min(output.outputSize.width * 0.50, output.settings.drawerLength * 1.6)),
                        depth: output.settings.drawerDepth })

                    content: Item {
                        MediaCenter {
                            anchors {
                                fill: parent
                                bottomMargin: output.reservation[3]
                            }
                            visualStyle: output.visualStyle
                            media: output.media
                            system: output.system
                            expanded: view.targetIndex === view.sections.indexOf(mediaSection)
                            onDismissed: view.closeSection()
                        }
                    }
                },
                FrameSection {
                    id: launcherSection

                    sectionId: "launcher"
                    hoverOpens: false
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Top, position: 0.52, shoulderFraction: 0.07,
                        length: Math.round(Math.min(output.outputSize.width * 0.51, output.settings.drawerLength * 1.7)),
                        depth: output.settings.drawerDepth })

                    collapsedContent: FrameButton {
                        visualStyle: output.visualStyle
                        compact: true
                        text: "⌄"
                        description: qsTr("Applications and windows")
                        onClicked: output.launcherRequested()
                    }

                    content: Item {
                        Launcher {
                            anchors {
                                fill: parent
                                topMargin: output.reservation[1]
                            }

                            visualStyle: output.visualStyle
                            catalog: output.catalog
                            desktop: output.desktop
                            opened: output.launcherOpen
                            onDismissed: output.closeLauncher()
                            onMediaRequested: output.toggleMedia()
                            onDashboardRequested: page => output.openDashboard(page)
                        }
                    }
                }
            ]
        }
    }
}

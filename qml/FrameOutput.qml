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
    required property NotificationState notices
    required property bool notificationsEnabled
    required property LauncherCatalog catalog

    readonly property bool launcherOpen: view.explicitIndex === view.sections.indexOf(launcherSection)
        && view.explicitIndex !== -1
    readonly property rect launcherBounds: view.metrics.contentBounds(view.sections.indexOf(launcherSection), 1)
    readonly property bool launcherFits: mapSurfaces && launcherBounds.width >= 160 && launcherBounds.height >= 115
    property string launcherPreviousWindow: ""
    property Item activeTrayMenu
    property NotificationEntry toast
    property bool toastContent: false
    property bool osdContent: false
    property real toastReveal: 1
    property real osdReveal: 1
    property real notificationLength: toastContent ? Math.min(outputSize.height * 0.28, 168)
        : Math.min(outputSize.height * 0.36, settings.drawerLength)
    property string osdKind: ""
    property real osdLevel: 0
    property bool osdMuted: false
    readonly property int notificationsIndex: view.sections.indexOf(notificationsSection)
    readonly property int mediaIndex: view.sections.indexOf(mediaSection)
    readonly property bool toastHovered: view.temporaryIndex === notificationsIndex
        && view.hoveredIndex === notificationsIndex && notificationsIndex >= 0
    readonly property bool presentationBlocked: view.explicitIndex !== -1 || activeTrayMenu !== null || toastHovered
    signal launcherRequested()

    Behavior on notificationLength {
        enabled: notificationsSection.progress > 0 && output.settings.expandDuration > 0
        NumberAnimation { duration: output.settings.expandDuration; easing.type: Easing.InOutSine }
    }

    function trayMenuChanged(icon: Item, visible: bool): void {
        if (visible) {
            closeLauncher();
            clearPresentation();
            activeTrayMenu = icon;
        } else if (activeTrayMenu === icon) {
            activeTrayMenu = null;
        }
    }

    onLauncherFitsChanged: {
        if (!launcherFits)
            closeLauncher();
    }

    function openLauncher(): bool {
        launcherPreviousWindow = desktop.focusedWindow?.address ?? "";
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
        if (view.explicitIndex === mediaIndex)
            view.closeSection();
        else if (view.openSection(mediaSection))
            osdContent = false;
    }

    function toggleNotifications(): void {
        if (view.explicitIndex === notificationsIndex)
            view.closeSection();
        else if (view.openSection(notificationsSection))
            toastContent = false;
    }

    function showToast(entry: NotificationEntry): bool {
        const bounds = view.metrics.contentBounds(notificationsIndex, 1);
        if (!view.acceptsPresentation || bounds.width < 136 || bounds.height < 90)
            return false;
        toast = entry;
        toastContent = true;
        toastReveal = Math.min(1, 200
            / (view.metrics.contentBounds(notificationsIndex, 1).width - reservation[2]));
        view.present(notificationsIndex, toastReveal);
        if (!toastHovered)
            toastTimer.restart();
        return true;
    }

    function showOsd(kind: string, value: real, muted: bool): bool {
        const bounds = view.metrics.contentBounds(mediaIndex, 1);
        const depth = bounds.height - reservation[3];
        if (!view.acceptsPresentation || bounds.width < 120 || depth < 42)
            return false;
        osdKind = kind;
        osdLevel = value;
        osdMuted = muted;
        osdContent = true;
        osdReveal = Math.min(1, 58 / depth);
        view.present(mediaIndex, osdReveal);
        osdTimer.restart();
        return true;
    }

    function clearPresentation(): void { view.closeTemporary(); }

    function clearOsd(kind: string): void {
        if (view.temporaryIndex === mediaIndex && osdKind === kind)
            clearPresentation();
    }

    onToastHoveredChanged: {
        if (toastHovered)
            toastTimer.stop();
        else if (view.temporaryIndex === notificationsIndex && notificationsIndex >= 0)
            toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 5000
        onTriggered: output.clearPresentation()
    }

    Timer {
        id: osdTimer
        interval: output.settings.osdDuration
        onTriggered: output.clearPresentation()
    }

    Connections {
        target: output.toast
        function onFinished(): void {
            if (view.temporaryIndex === output.notificationsIndex)
                output.clearPresentation();
        }
    }

    Connections {
        target: output.notices
        function onDndChanged(): void {
            if (output.notices.dnd && view.temporaryIndex === output.notificationsIndex)
                output.clearPresentation();
        }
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

    onActiveWorkspaceChanged: closeLauncher()
    onSpecialWorkspaceChanged: closeLauncher()

    Connections {
        target: output.desktop

        function onWorkspaceActivating(): void { output.closeLauncher(); }
        function onFocusedWindowChanged(): void {
            const address = output.desktop.focusedWindow?.address;
            if (address && address !== output.launcherPreviousWindow)
                output.closeLauncher();
        }
    }

    component OutputReservation: Reservation {
        screen: output.screen
        visible: output.mapSurfaces && thickness > 0
    }

    OutputReservation { edge: Qt.LeftEdge; thickness: output.reservation[0] }
    OutputReservation { edge: Qt.TopEdge; thickness: output.reservation[1] }
    OutputReservation { edge: Qt.RightEdge; thickness: output.reservation[2] }
    OutputReservation { edge: Qt.BottomEdge; thickness: output.reservation[3] }

    WlrLayershell {
        id: surface

        screen: output.screen
        visible: output.mapSurfaces && view.metrics.visible
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        layer: WlrLayer.Top
        keyboardFocus: output.launcherOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        onWindowDestroyed: output.closeLauncher()
        namespace: output.visualStyle.glass ? "limbus-glass" : "limbus-solid"

        anchors { top: true; right: true; bottom: true; left: true }
        mask: Region { id: inputMask }

        HyprlandFocusGrab {
            active: output.launcherOpen
            windows: [surface]
            onCleared: output.closeLauncher()
        }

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
            holdTarget: output.activeTrayMenu !== null

            onTemporaryIndexChanged: {
                if (temporaryIndex !== output.notificationsIndex)
                    toastTimer.stop();
                if (temporaryIndex !== output.mediaIndex)
                    osdTimer.stop();
            }

            onTargetIndexChanged: {
                if (targetIndex === output.notificationsIndex && temporaryIndex !== targetIndex)
                    output.toastContent = false;
                if (targetIndex === output.mediaIndex && temporaryIndex !== targetIndex)
                    output.osdContent = false;
            }

            sections: [
                FrameSection {
                    sectionId: "menu"
                    hoverOpens: false
                    geometry: ({ edge: FrameGeometry.Left, position: 0.06, length: 38, depth: 0,
                        shoulderFraction: 0, activationLength: 36 })
                    collapsedContent: FrameButton {
                        visualStyle: output.visualStyle
                        compact: true
                        glyph: "menu"
                        description: qsTr("Applications and windows")
                        onClicked: output.launcherRequested()
                    }
                },
                FrameSection {
                    sectionId: "workspaces"
                    loadOnExpand: true
                    geometry: ({ edge: FrameGeometry.Left, position: 0.22, shoulderFraction: 0.06,
                        activationLength: 168,
                        length: Math.round(Math.min(output.outputSize.height * 0.24, output.settings.drawerLength)),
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
                    geometry: ({ edge: FrameGeometry.Left, position: 0.58, shoulderFraction: 0.045,
                        activationLength: 416, independentActivation: true,
                        length: Math.round(Math.min(output.outputSize.height * 0.29, output.settings.drawerLength)),
                        depth: output.settings.drawerDepth })

                    collapsedContent: Component {
                        Loader {
                            active: output.system !== null
                            sourceComponent: DashboardStrip {
                                system: output.system
                                media: output.media
                                desktop: output.desktop
                                notices: output.notices
                                visualStyle: output.visualStyle
                                onMediaRequested: output.toggleMedia()
                                onNotificationsRequested: output.toggleNotifications()
                                onTrayMenuChanged: (icon, visible) => output.trayMenuChanged(icon, visible)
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
                            onTrayMenuChanged: (icon, visible) => output.trayMenuChanged(icon, visible)
                            onDismissed: view.closeSection()
                            screenName: output.screen?.name ?? ""
                            screenDescription: output.monitor?.lastIpcObject.description ?? ""
                            internalScreen: /^(eDP|LVDS|DSI)-/.test(screenName)
                            screenSize: output.outputSize
                        }
                    }
                },
                FrameSection {
                    id: notificationsSection

                    sectionId: "notifications"
                    loadOnExpand: true
                    contentReveal: output.toastContent ? output.toastReveal : 1
                    geometry: ({ edge: FrameGeometry.Right, position: 0.50, shoulderFraction: 0.06,
                        length: Math.round(output.notificationLength),
                        depth: output.settings.drawerDepth })

                    content: Item {
                        Loader {
                            anchors {
                                fill: parent
                                margins: output.visualStyle.spacing
                                rightMargin: output.reservation[2] + output.visualStyle.spacing
                            }
                            active: !output.toastContent
                            sourceComponent: NotificationCenter {
                                visualStyle: output.visualStyle
                                system: output.system
                                notices: output.notices
                                expanded: view.targetIndex === output.notificationsIndex
                                pinned: view.explicitIndex === output.notificationsIndex
                                enabledAtLaunch: output.notificationsEnabled
                                onDismissed: view.closeSection()
                            }
                        }

                        Loader {
                            anchors {
                                verticalCenter: parent.verticalCenter
                                left: parent.left
                                right: parent.right
                                margins: output.visualStyle.spacing
                                rightMargin: output.reservation[2] + output.visualStyle.spacing
                            }
                            active: output.toastContent && output.toast !== null
                            sourceComponent: NotificationCard {
                                entry: output.toast
                                now: output.system.clock.date
                                visualStyle: output.visualStyle
                                compact: true
                                onDismissed: output.toast?.live?.dismiss()
                            }
                        }
                    }
                },
                FrameSection {
                    id: mediaSection

                    sectionId: "media"
                    loadOnExpand: true
                    contentInteractive: !output.osdContent
                    contentReveal: output.osdContent ? output.osdReveal : 1
                    geometry: ({ edge: FrameGeometry.Bottom, position: 0.52, shoulderFraction: 0.08,
                        length: Math.round(Math.min(output.outputSize.width * 0.50, output.settings.drawerLength * 1.6)),
                        depth: output.settings.drawerDepth })

                    content: Item {
                        Loader {
                            anchors {
                                fill: parent
                                bottomMargin: output.reservation[3]
                            }
                            active: !output.osdContent
                            sourceComponent: MediaCenter {
                                visualStyle: output.visualStyle
                                media: output.media
                                system: output.system
                                expanded: view.targetIndex === output.mediaIndex
                                onDismissed: view.closeSection()
                            }
                        }

                        Loader {
                            anchors {
                                fill: parent
                                margins: output.visualStyle.spacing
                                bottomMargin: output.reservation[3] + output.visualStyle.spacing
                            }
                            active: output.osdContent
                            sourceComponent: LevelOsd {
                                visualStyle: output.visualStyle
                                kind: output.osdKind
                                level: output.osdLevel
                                muted: output.osdMuted
                            }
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
                        glyph: "launcher"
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

//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Limbus.Core
import "adapters"

ShellRoot {
    id: shell

    readonly property bool mapSurfaces: Quickshell.env("LIMBUS_PREFLIGHT") !== "1"
    readonly property bool notificationsEnabled: mapSurfaces
        && (Quickshell.env("LIMBUS_NOTIFICATIONS") === "1" || (Quickshell.env("LIMBUS_REPLACING") === "1"
            && Quickshell.env("LIMBUS_NOTIFICATIONS") !== "0"))

    Standalone { id: launchSettings }
    LauncherCatalog { id: applicationCatalog }

    function focusedOutput(): FrameOutput {
        const outputs = screenOutputs.instances.filter(instance => (instance as FrameOutput).mapSurfaces);
        return outputs.find(instance => (instance as FrameOutput).monitor === desktopState.focusedMonitor) as FrameOutput
            ?? outputs[0] as FrameOutput ?? null;
    }

    function unsolicitedTarget(): FrameOutput {
        return screenOutputs.instances.some(instance => (instance as FrameOutput).presentationBlocked)
            ? null : focusedOutput();
    }

    function clearOtherPresentations(chosen: FrameOutput): void {
        for (const instance of screenOutputs.instances) {
            const output = instance as FrameOutput;
            if (output !== chosen)
                output.clearPresentation();
        }
    }

    function closeLaunchers(): string {
        for (const instance of screenOutputs.instances) {
            const output = instance as FrameOutput;
            if (output.closeLauncher())
                return output.screen?.name ?? "";
        }
        return "";
    }

    function showLauncher(output: FrameOutput, toggle: bool): string {
        if (!output)
            return "";
        if (toggle && output.launcherOpen) {
            output.closeLauncher();
            return "";
        }
        if (!output.launcherOpen) {
            closeLaunchers();
            if (!output.openLauncher())
                return "";
            applicationCatalog.refresh();
        }
        return output.screen?.name ?? "";
    }
    HyprlandState { id: desktopState; interactive: shell.mapSurfaces }

    Loader {
        id: systemLoader
        active: shell.mapSurfaces
        sourceComponent: SystemState {}
    }

    Loader {
        id: mediaLoader
        active: shell.mapSurfaces
        sourceComponent: MediaState {}
    }

    Loader {
        id: notificationsLoader
        active: shell.notificationsEnabled && systemLoader.item !== null
        sourceComponent: NotificationState { tools: (systemLoader.item as SystemState).tools }
    }

    Connections {
        target: notificationsLoader.item as NotificationState

        function onReceivedEntry(entry: NotificationEntry): void {
            const notices = notificationsLoader.item as NotificationState;
            if (!notices.available || notices.dnd || entry.data?.limited)
                return;
            const output = shell.unsolicitedTarget();
            if (output?.showToast(entry))
                shell.clearOtherPresentations(output);
        }
    }

    Connections {
        target: systemLoader.item as SystemState

        function onLevelChanged(kind: string, value: real, muted: bool): void {
            if (value < 0) {
                for (const instance of screenOutputs.instances)
                    (instance as FrameOutput).clearOsd(kind);
                return;
            }
            const output = shell.unsolicitedTarget();
            if (output?.showOsd(kind, value, muted))
                shell.clearOtherPresentations(output);
        }
    }

    OmarchyPalette {
        id: omarchy
        enabled: Quickshell.env("LIMBUS_THEME") === "omarchy"
    }

    VisualStyle {
        id: style
        systemPalette: omarchy.palette
    }

    Variants {
        id: screenOutputs

        model: Quickshell.screens

        FrameOutput {
            id: frameOutput

            required property ShellScreen modelData

            screen: modelData
            settings: launchSettings
            visualStyle: style
            desktop: desktopState
            mapSurfaces: shell.mapSurfaces
            system: systemLoader.item as SystemState
            media: mediaLoader.item as MediaState
            notices: notificationsLoader.item as NotificationState
            notificationsEnabled: shell.notificationsEnabled
            catalog: applicationCatalog
            onLauncherRequested: shell.showLauncher(frameOutput, true)
        }
    }

    IpcHandler {
        target: "launcher"

        function open(): string { return shell.showLauncher(shell.focusedOutput(), false); }
        function toggle(): string { return shell.showLauncher(shell.focusedOutput(), true); }
        function close(): string { return shell.closeLaunchers(); }
    }

    IpcHandler {
        target: "limbus"

        function outputs(): string {
            const result = {};
            for (const instance of screenOutputs.instances) {
                const output = instance as FrameOutput;
                if (output.monitor && output.reservation.some(thickness => thickness > 0))
                    result[output.screen.name] = output.reservation;
            }
            return JSON.stringify(result);
        }
    }
}

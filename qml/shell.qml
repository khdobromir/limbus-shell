//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Limbus.Core
import "adapters"

ShellRoot {
    id: shell

    readonly property bool preflight: Quickshell.env("LIMBUS_PREFLIGHT") === "1"
    readonly property bool mapSurfaces: config.ready && !preflight
    readonly property bool notificationsEnabled: mapSurfaces && config.effective.notifications.server

    Configuration { id: config }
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

    function closeTopSections(): void {
        for (const instance of screenOutputs.instances)
            (instance as FrameOutput).closeTopSection();
    }

    function closeLauncher(): string {
        const output = screenOutputs.instances.find(instance => (instance as FrameOutput).launcherOpen) as FrameOutput;
        return output?.closeTopSection() ? output.screen?.name ?? "" : "";
    }

    function showTop(output: FrameOutput, settings: bool, toggle: bool): string {
        if (!output)
            return "";
        const opened = settings ? output.settingsOpen : output.launcherOpen;
        if (opened && toggle) {
            output.closeTopSection();
            return "";
        }
        if (!opened) {
            closeTopSections();
            if (!output.openTopSection(settings))
                return "";
            if (!settings)
                applicationCatalog.refresh();
        }
        return output.screen?.name ?? "";
    }

    HyprlandState { id: desktopState; interactive: shell.mapSurfaces }

    Loader {
        id: systemLoader
        active: shell.mapSurfaces
        sourceComponent: SystemState { settings: config }
    }

    Loader {
        id: mediaLoader
        active: shell.mapSurfaces
        sourceComponent: MediaState { preferPlaying: config.effective.media?.selection !== "stable" }
    }

    Loader {
        id: notificationsLoader
        active: shell.notificationsEnabled && systemLoader.item !== null
        sourceComponent: NotificationState {
            settings: config
            tools: (systemLoader.item as SystemState).tools
        }
    }

    Connections {
        target: notificationsLoader.item as NotificationState

        function onReceivedEntry(entry: NotificationEntry): void {
            const notices = notificationsLoader.item as NotificationState;
            if (!notices.allowsBanner(entry))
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
            const policy = config.effective.osd;
            if (!policy.enabled || !policy[kind])
                return;
            const output = shell.unsolicitedTarget();
            if (output?.showOsd(kind, value, muted))
                shell.clearOtherPresentations(output);
        }
    }

    OmarchyPalette {
        id: omarchy
        enabled: shell.mapSurfaces && config.effective.appearance.theme === "omarchy"
    }

    VisualStyle {
        id: style
        appearance: config.effective.appearance ?? ({})
        overrides: config.overrides.appearance ?? ({})
        systemPalette: omarchy.enabled ? omarchy.palette : ({})
    }

    Variants {
        id: screenOutputs

        model: config.ready ? Quickshell.screens : []

        FrameOutput {
            id: frameOutput

            required property ShellScreen modelData

            screen: modelData
            settings: config
            visualStyle: style
            desktop: desktopState
            mapSurfaces: shell.mapSurfaces
            system: systemLoader.item as SystemState
            media: mediaLoader.item as MediaState
            notices: notificationsLoader.item as NotificationState
            notificationsEnabled: shell.notificationsEnabled
            catalog: applicationCatalog
            onLauncherRequested: shell.showTop(frameOutput, false, true)
            onSettingsRequested: shell.showTop(frameOutput, true, true)
        }
    }

    IpcHandler {
        target: "launcher"

        function open(): string { return shell.showTop(shell.focusedOutput(), false, false); }
        function toggle(): string { return shell.showTop(shell.focusedOutput(), false, true); }
        function close(): string { return shell.closeLauncher(); }
    }

    IpcHandler {
        target: "settings"

        function open(): string { return shell.showTop(shell.focusedOutput(), true, false); }
        function toggle(): string { return shell.showTop(shell.focusedOutput(), true, true); }
        function reload(): void { config.reload(); }
        function reset(): bool { return !shell.preflight && config.save(config.revision, {}, true); }
        function status(): string {
            return JSON.stringify({
                path: config.path, ready: config.ready, busy: config.busy, revision: config.revision,
                error: config.error, saveError: config.saveError, effective: config.effective,
                requested: config.requested, overrides: config.overrides, restartPending: config.restartPending
            });
        }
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

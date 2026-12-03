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

    Standalone { id: launchSettings }
    LauncherCatalog { id: applicationCatalog }

    function launcherTarget(): FrameOutput {
        const outputs = screenOutputs.instances.filter(instance => (instance as FrameOutput).mapSurfaces);
        return outputs.find(instance => (instance as FrameOutput).monitor === desktopState.focusedMonitor) as FrameOutput
            ?? outputs[0] as FrameOutput ?? null;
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
            catalog: applicationCatalog
            onLauncherRequested: shell.showLauncher(frameOutput, true)
        }
    }

    IpcHandler {
        target: "launcher"

        function open(): string { return shell.showLauncher(shell.launcherTarget(), false); }
        function toggle(): string { return shell.showLauncher(shell.launcherTarget(), true); }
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

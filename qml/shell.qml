pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "adapters"

ShellRoot {
    id: shell

    readonly property bool mapSurfaces: Quickshell.env("LIMBUS_PREFLIGHT") !== "1"

    Standalone { id: launchSettings }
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
            required property ShellScreen modelData

            screen: modelData
            settings: launchSettings
            visualStyle: style
            desktop: desktopState
            mapSurfaces: shell.mapSurfaces
            system: systemLoader.item as SystemState
            media: mediaLoader.item as MediaState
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

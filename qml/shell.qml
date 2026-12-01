pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "adapters"

ShellRoot {
    Standalone { id: launchSettings }

    OmarchyPalette {
        id: omarchy
        enabled: Quickshell.env("LIMBUS_THEME") === "omarchy"
    }

    VisualStyle {
        id: style
        systemPalette: omarchy.palette
    }

    Variants {
        model: Quickshell.screens

        FrameOutput {
            required property ShellScreen modelData

            screen: modelData
            settings: launchSettings
            visualStyle: style
        }
    }
}

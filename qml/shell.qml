pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "adapters"

ShellRoot {
    Standalone { id: launchSettings }

    Variants {
        model: Quickshell.screens

        FrameOutput {
            required property ShellScreen modelData

            screen: modelData
            settings: launchSettings
        }
    }
}

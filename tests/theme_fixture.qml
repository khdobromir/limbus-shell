pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Limbus.Core
import "adapters"

ShellRoot {
    id: root

    function report(): void { console.info("PALETTE", style.background, style.foreground); }

    Configuration { id: config }
    OmarchyPalette { id: theme; enabled: true }
    VisualStyle {
        id: style

        appearance: config.effective.appearance ?? ({})
        overrides: config.overrides.appearance ?? ({})
        systemPalette: theme.palette
        onBackgroundChanged: Qt.callLater(root.report)
        onForegroundChanged: Qt.callLater(root.report)
    }

    Component.onCompleted: Qt.callLater(root.report)
}

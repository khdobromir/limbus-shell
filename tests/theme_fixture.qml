pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "adapters"

ShellRoot {
    id: root

    function report(): void { console.info("PALETTE", style.background, style.foreground); }

    OmarchyPalette { id: theme; enabled: true }
    VisualStyle {
        id: style

        systemPalette: theme.palette
        onBackgroundChanged: Qt.callLater(root.report)
        onForegroundChanged: Qt.callLater(root.report)
    }

    Component.onCompleted: Qt.callLater(root.report)
}

import QtQuick
import Quickshell

QtObject {
    id: settings

    readonly property int thickness: dimension("LIMBUS_THICKNESS", 15)
    readonly property int primaryWidth: dimension("LIMBUS_PRIMARY_WIDTH", 40)
    readonly property int radius: dimension("LIMBUS_RADIUS", 16)
    readonly property int drawerDepth: dimension("LIMBUS_DRAWER_DEPTH", 280)
    readonly property int drawerLength: dimension("LIMBUS_DRAWER_LENGTH", 360)
    readonly property bool animations: Quickshell.env("LIMBUS_ANIMATIONS") !== "0"
    readonly property int expandDuration: animations ? dimension("LIMBUS_EXPAND_MS", 220) : 0
    readonly property int collapseDuration: animations ? dimension("LIMBUS_COLLAPSE_MS", 180) : 0
    readonly property int activationDelay: dimension("LIMBUS_HOVER_MS", 100)
    readonly property int collapseDelay: dimension("LIMBUS_LEAVE_MS", 200)
    readonly property int osdDuration: Math.max(250, dimension("LIMBUS_OSD_MS", 1500))

    function dimension(name: string, fallback: int): int {
        const text = Quickshell.env(name);
        const value = Number(text);
        return /^[0-9]+$/.test(text) && value <= 2147483647 ? value : fallback;
    }
}

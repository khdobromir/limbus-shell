import QtQuick
import Quickshell

QtObject {
    id: settings

    readonly property bool glass: Quickshell.env("LIMBUS_MATERIAL") === "glass"
    readonly property int thickness: dimension("LIMBUS_THICKNESS", 15)
    readonly property int radius: dimension("LIMBUS_RADIUS", 16)
    readonly property int drawerDepth: dimension("LIMBUS_DRAWER_DEPTH", 280)
    readonly property int drawerLength: dimension("LIMBUS_DRAWER_LENGTH", 360)
    readonly property bool animations: Quickshell.env("LIMBUS_ANIMATIONS") !== "0"
    readonly property int expandDuration: animations ? dimension("LIMBUS_EXPAND_MS", 220) : 0
    readonly property int collapseDuration: animations ? dimension("LIMBUS_COLLAPSE_MS", 180) : 0
    readonly property int activationDelay: dimension("LIMBUS_HOVER_MS", 100)
    readonly property int collapseDelay: dimension("LIMBUS_LEAVE_MS", 200)

    readonly property color background: omarchy.background || fallbackColor("BACKGROUND", "#181b21")
    readonly property color foreground: omarchy.foreground || fallbackColor("FOREGROUND", "#e8edf4")
    readonly property color accent: omarchy.accent || fallbackColor("ACCENT", "#8cb4ee")
    readonly property color muted: omarchy.muted || fallbackColor("MUTED", "#7d899a")
    readonly property color border: omarchy.border || fallbackColor("BORDER", "#a6b6ca")
    readonly property color fill: Qt.rgba(background.r, background.g, background.b,
        glass ? glassOpacity() : 1)
    readonly property color outline: Qt.rgba(border.r, border.g, border.b, glass ? 0.42 : 0)

    readonly property OmarchyPalette omarchy: OmarchyPalette {
        enabled: Quickshell.env("LIMBUS_THEME") === "omarchy"
    }

    function dimension(name: string, fallback: int): int {
        const text = Quickshell.env(name);
        const value = Number(text);
        return /^[0-9]+$/.test(text) && value <= 2147483647 ? value : fallback;
    }

    function fallbackColor(name: string, fallback: color): color {
        const text = Quickshell.env("LIMBUS_" + name);
        return /^#[0-9a-f]{6}$/i.test(text) ? text : fallback;
    }

    function glassOpacity(): real {
        const text = Quickshell.env("LIMBUS_GLASS_OPACITY") ?? "";
        const value = Number(text);
        return text.trim() && value >= 0.1 && value <= 1 ? value : 0.72;
    }
}

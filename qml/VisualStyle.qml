import QtQuick
import Quickshell

QtObject {
    required property var systemPalette

    readonly property bool glass: Quickshell.env("LIMBUS_MATERIAL") === "glass"
    readonly property color background: systemPalette.background || overrideColor("BACKGROUND", "#181b21")
    readonly property real backgroundLuminance: luminance(background)
    readonly property bool light: backgroundLuminance + 0.05 >= Math.sqrt(0.05 * 1.05)
    readonly property color foreground: systemPalette.foreground || overrideColor("FOREGROUND", fallbackForeground())
    readonly property color accent: systemPalette.accent || overrideColor("ACCENT",
        light ? "#275d9e" : "#8cb4ee")
    readonly property color muted: systemPalette.muted
        ? Qt.tint(foreground, withAlpha(systemPalette.muted, 0.35))
        : overrideColor("MUTED", Qt.tint(foreground, withAlpha(background, 0.35)))
    readonly property color border: systemPalette.border || overrideColor("BORDER",
        Qt.tint(background, withAlpha(foreground, 0.3)))

    readonly property color surface: Qt.tint(background, withAlpha(foreground, 0.06))
    readonly property color hover: Qt.tint(background, withAlpha(foreground, 0.12))
    readonly property color selected: Qt.tint(background, withAlpha(accent, 0.18))
    readonly property color fill: withAlpha(background, glass ? opacitySetting("GLASS_OPACITY", 0.1, 0.85) : 1)
    readonly property color outline: withAlpha(border, glass ? opacitySetting("GLASS_OUTLINE_OPACITY", 0, 0.15) : 0)

    readonly property font textFont: Application.font
    readonly property font headingFont: {
        const font = textFont;
        font.weight = Font.DemiBold;
        return font;
    }
    readonly property int spacing: 8
    readonly property int componentRadius: 6
    readonly property color urgent: systemPalette.urgent || (light ? "#9a342c" : "#ffad9f")

    function linear(channel: real): real {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
    }

    function luminance(color: color): real {
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
    }

    function fallbackForeground(): color {
        const preferred = Qt.color(light ? "#20242b" : "#e8edf4");
        const ink = luminance(preferred);
        const contrast = (Math.max(ink, backgroundLuminance) + 0.05)
            / (Math.min(ink, backgroundLuminance) + 0.05);
        return contrast >= 4.5 ? preferred : light ? "#000000" : "#ffffff";
    }

    function overrideColor(name: string, fallback: color): color {
        const text = Quickshell.env("LIMBUS_" + name);
        return /^#[0-9a-f]{6}$/i.test(text) ? text : fallback;
    }

    function opacitySetting(name: string, minimum: real, fallback: real): real {
        const text = Quickshell.env("LIMBUS_" + name) ?? "";
        const value = Number(text);
        return text.trim() && value >= minimum && value <= 1 ? value : fallback;
    }

    function withAlpha(color: color, alpha: real): color {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }
}

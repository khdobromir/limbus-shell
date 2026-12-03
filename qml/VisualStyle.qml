import QtQuick

QtObject {
    required property var systemPalette
    required property var appearance
    required property var overrides

    readonly property bool glass: appearance.material === "glass"
    readonly property color background: systemPalette.background || paletteColor("background") || "#181b21"
    readonly property real backgroundLuminance: luminance(background)
    readonly property bool light: backgroundLuminance + 0.05 >= Math.sqrt(0.05 * 1.05)
    readonly property color foreground: systemPalette.foreground || paletteColor("foreground") || fallbackForeground()
    readonly property color accent: systemPalette.accent || paletteColor("accent") || (light ? "#275d9e" : "#8cb4ee")
    readonly property color muted: systemPalette.muted
        ? Qt.tint(foreground, withAlpha(systemPalette.muted, 0.35))
        : paletteColor("muted") || Qt.tint(foreground, withAlpha(background, 0.35))
    readonly property color border: systemPalette.border || paletteColor("border")
        || Qt.tint(background, withAlpha(foreground, 0.3))

    readonly property color surface: Qt.tint(background, withAlpha(foreground, 0.06))
    readonly property color hover: Qt.tint(background, withAlpha(foreground, 0.12))
    readonly property color selected: Qt.tint(background, withAlpha(accent, 0.18))
    readonly property color fill: withAlpha(background, glass ? appearance.glassOpacity : 1)
    readonly property color outline: withAlpha(border, glass ? appearance.outlineOpacity : 0)

    readonly property font textFont: {
        const font = Application.font;
        if (appearance.fontFamily)
            font.family = appearance.fontFamily;
        if (appearance.textSize)
            font.pixelSize = appearance.textSize;
        return font;
    }
    readonly property font headingFont: {
        const font = textFont;
        font.weight = Font.DemiBold;
        return font;
    }
    readonly property int spacing: 8
    readonly property int componentRadius: appearance.controlRadius ?? 6
    readonly property color urgent: systemPalette.urgent || paletteColor("urgent") || (light ? "#9a342c" : "#ffad9f")

    function paletteColor(key: string): string {
        return appearance.theme !== "standalone" || overrides[key] ? appearance[key] ?? "" : "";
    }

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

    function withAlpha(color: color, alpha: real): color {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }
}

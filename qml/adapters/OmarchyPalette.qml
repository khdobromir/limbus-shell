import QtQuick
import Quickshell
import Quickshell.Io

FileView {
    id: theme

    required property bool enabled

    readonly property string background: colorValue("background")
    readonly property string foreground: colorValue("foreground")
    readonly property string accent: colorValue("accent")
    readonly property string muted: colorValue("muted")
    readonly property string border: colorValue("selection")

    property string rootKeys: ""

    path: enabled ? Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/colors.toml" : ""
    onLoaded: theme.rootKeys = text().split(/^\s*\[/m, 1)[0]
    onLoadFailed: error => console.warn("Limbus: Omarchy palette unavailable, using fallback (" + error + ")")

    function colorValue(key: string): string {
        const entry = new RegExp("^\\s*" + key + "\\s*=\\s*([\"'])(#[0-9a-fA-F]{6})\\1\\s*(?:#.*)?$", "m");
        const match = entry.exec(theme.rootKeys);
        return match ? match[2] : "";
    }
}

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme

    required property bool enabled

    readonly property string directory: enabled
        ? Quickshell.env("HOME") + "/.local/state/omarchy/current/theme" : ""
    readonly property var palette: theme.snapshot

    property var snapshot: ({})
    property string lastRead: ""

    readonly property FileView colors: FileView {
        path: theme.directory ? theme.directory + "/colors.toml" : ""
        watchChanges: true
        preload: false
        blockAllReads: true
        printErrors: false
        onFileChanged: Qt.callLater(theme.refresh)
    }

    // FileView 0.3.2 watches the path's parent even when the path is a directory.
    // Omarchy replaces the theme entry within current; watching the old inode misses that swap.
    readonly property FileView directoryWatch: FileView {
        path: theme.directory
        watchChanges: true
        preload: false
        onFileChanged: Qt.callLater(theme.refresh)
    }

    Component.onCompleted: Qt.callLater(theme.refresh)

    function refresh(): void {
        if (!theme.enabled)
            return;

        // Reattach to the current file and parent before making the small local read.
        colors.reload();
        const raw = colors.text();
        if (raw === lastRead)
            return;
        lastRead = raw;

        const keys = raw.split(/^\s*\[/m, 1)[0];
        const background = colorValue(keys, "background");
        const foreground = colorValue(keys, "foreground");
        if (background && foreground) {
            snapshot = {
                background: background,
                foreground: foreground,
                accent: colorValue(keys, "accent"),
                muted: colorValue(keys, "muted"),
                border: colorValue(keys, "selection")
            };
        }
    }

    function colorValue(keys: string, key: string): string {
        const entry = new RegExp("^[ \\t]*" + key + "[ \\t]*=[ \\t]*([\"'])(#[0-9a-fA-F]{6})\\1[ \\t]*(?:#.*)?$", "m");
        const match = entry.exec(keys);
        return match ? match[2] : "";
    }
}

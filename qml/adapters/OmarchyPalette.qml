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
    property bool reloadPending: false

    readonly property FileView colors: FileView {
        watchChanges: true
        blockLoading: false
        printErrors: false
        onFileChanged: theme.scheduleReload()
        onLoaded: {
            if (theme.enabled && !theme.reloadPending)
                theme.publish(text());
        }
    }

    // FileView 0.3.2 watches the path's parent even when the path is a directory.
    // Omarchy replaces the theme entry within current; watching the old inode misses that swap.
    readonly property FileView directoryWatch: FileView {
        path: theme.directory
        watchChanges: true
        preload: false
        onFileChanged: theme.scheduleReload()
    }

    onDirectoryChanged: scheduleReload()
    Component.onCompleted: scheduleReload()

    function scheduleReload(): void {
        reloadPending = true;
        Qt.callLater(theme.refresh);
    }

    function refresh(): void {
        // Changing the path cancels an in-flight read; reload() alone can reuse it.
        colors.path = "";
        directoryWatch.reload();
        reloadPending = false;
        if (directory)
            colors.path = directory + "/colors.toml";
    }

    function publish(raw: string): void {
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
                urgent: colorValue(keys, "red"),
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

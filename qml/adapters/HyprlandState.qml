pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

QtObject {
    id: state

    required property bool interactive
    readonly property bool canLogOut: interactive && Quickshell.env("LIMBUS_REPLACING") !== "1"
    readonly property HyprlandMonitor focusedMonitor: Hyprland.focusedMonitor
    readonly property list<HyprlandToplevel> windows: Hyprland.toplevels.values
    property var keyboards: []
    property string keyboardError: ""
    property bool keyboardRefreshPending: false
    readonly property var mainKeyboard: keyboards.find(keyboard => keyboard.main) ?? keyboards[0]

    readonly property Process keyboardQuery: Process {
        running: state.interactive
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const devices = JSON.parse(text);
                    if (Array.isArray(devices.keyboards))
                        state.keyboards = devices.keyboards;
                } catch (error) {
                    state.keyboardError = qsTr("Keyboard layouts unavailable.");
                }
            }
        }
        onExited: {
            if (state.keyboardRefreshPending) {
                state.keyboardRefreshPending = false;
                Qt.callLater(state.refreshKeyboards);
            }
        }
    }

    readonly property Process keyboardSwitch: Process {
        stdout: StdioCollector { id: switchResult }
        onExited: (code, status) => {
            state.keyboardError = code === 0 && switchResult.text.trim() === "ok"
                ? "" : qsTr("Could not switch this keyboard layout.");
            state.refreshKeyboards();
        }
    }

    function refreshKeyboards(): void {
        if (!interactive)
            return;
        if (keyboardQuery.running)
            keyboardRefreshPending = true;
        else
            keyboardQuery.running = true;
    }

    function switchKeyboard(name: string, address: string): void {
        if (!interactive || keyboardSwitch.running || !/^[a-zA-Z0-9_:.+-]+$/.test(name)
            || !keyboards.some(keyboard => keyboard.name === name && keyboard.address === address))
            return;
        keyboardSwitch.command = ["hyprctl", "switchxkblayout", name, "next"];
        keyboardSwitch.running = true;
    }

    readonly property Toplevel waylandFocus: ToplevelManager.activeToplevel
    readonly property HyprlandToplevel focusedWindow: Hyprland.activeToplevel
        ?? (waylandFocus ? waylandFocus.HyprlandToplevel.handle : null)
    signal workspaceActivating()
    readonly property list<HyprlandWorkspace> workspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.address && workspace.monitor
            && !workspace.address.startsWith("special:")
            && !(workspace.id < -1 && (workspace.name === "special" || workspace.name.startsWith("special:"))))
        .sort((left, right) => (left.id > 0) !== (right.id > 0) ? (left.id > 0 ? -1 : 1)
            : left.id > 0 ? left.id - right.id : left.name.localeCompare(right.name))

    readonly property Connections events: Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (["activelayout", "configreloaded"].includes(event.name))
                Qt.callLater(state.refreshKeyboards);
            // These fields are snapshots in Quickshell, unlike titles and workspace membership.
            if (["openwindow", "changefloatingmode", "fullscreen"].includes(event.name))
                Qt.callLater(state.refreshWindows);
            else if (event.name === "activespecialv2")
                Qt.callLater(state.refreshMonitors);
        }
    }

    function refreshWindows(): void { Hyprland.refreshToplevels(); }
    function refreshMonitors(): void { Hyprland.refreshMonitors(); }

    function monitorFor(screen: ShellScreen): HyprlandMonitor {
        if (!screen)
            return null;
        return Hyprland.monitorFor(screen) ?? Hyprland.monitors.values.find(monitor => monitor.name === screen.name)
            ?? null;
    }

    function specialWorkspace(monitor: HyprlandMonitor): HyprlandWorkspace {
        const special = monitor?.lastIpcObject.specialWorkspace;
        if (!special?.address && !special?.name)
            return null;
        return Hyprland.workspaces.values.find(workspace =>
            workspace.monitor === monitor && (workspace.address === special.address
                || workspace.name === special.name)) ?? null;
    }

    function workspaceSelector(workspace: HyprlandWorkspace): string {
        if (!workspace || !workspaces.includes(workspace))
            return "";
        if (/^[1-9][0-9]*$/.test(workspace.address))
            return workspace.address;
        return "name:" + (workspace.id < -1 ? workspace.name : workspace.address);
    }

    function activate(workspace: HyprlandWorkspace): void {
        const selector = workspaceSelector(workspace);
        if (!selector || /[\x00-\x1f\x7f]/.test(selector))
            return;
        workspaceActivating();
        if (Hyprland.usingLua) {
            Hyprland.dispatch("function() local ws = hl.get_workspace(" + JSON.stringify(selector)
                + "); if ws then hl.dispatch(hl.dsp.focus({ workspace = ws })) end end");
        } else {
            Hyprland.dispatch("workspace " + selector);
        }
    }

    function windowSelector(window: HyprlandToplevel): string {
        const supplied = window ? window.address : "";
        const address = supplied.replace(/^0x/i, "");
        return /^[0-9a-f]*[1-9a-f][0-9a-f]*$/i.test(address) && Hyprland.toplevels.indexOf(window) >= 0
            ? "address:0x" + address : "";
    }

    function focus(window: HyprlandToplevel): void {
        const selector = windowSelector(window);
        if (!selector)
            return;
        if (Hyprland.usingLua) {
            Hyprland.dispatch("function() local win = hl.get_window(" + JSON.stringify(selector)
                + "); if win then hl.dispatch(hl.dsp.focus({ window = win })) end end");
        } else {
            Hyprland.dispatch("focuswindow " + selector);
        }
    }

    function close(window: HyprlandToplevel): void {
        const selector = windowSelector(window);
        if (!selector)
            return;
        if (window.wayland) {
            window.wayland.close();
        } else if (Hyprland.usingLua) {
            Hyprland.dispatch("function() local win = hl.get_window(" + JSON.stringify(selector)
                + "); if win then hl.dispatch(hl.dsp.window.close({ window = win })) end end");
        } else {
            Hyprland.dispatch("closewindow " + selector);
        }
    }

    function move(window: HyprlandToplevel, workspace: HyprlandWorkspace): void {
        const selector = windowSelector(window);
        const destination = workspaceSelector(workspace);
        if (!selector || !destination || window.workspace === workspace || /[\x00-\x1f\x7f]/.test(destination))
            return;
        if (Hyprland.usingLua) {
            Hyprland.dispatch("function() local win = hl.get_window(" + JSON.stringify(selector)
                + "); local ws = hl.get_workspace(" + JSON.stringify(destination)
                + "); if win and ws then hl.dispatch(hl.dsp.window.move({ window = win, workspace = ws, follow = false })) end end");
        } else if (!destination.includes(",")) {
            Hyprland.dispatch("movetoworkspacesilent " + destination + "," + selector);
        }
    }

    function logOut(): void {
        if (canLogOut)
            Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit");
    }

    function desktopEntry(window: HyprlandToplevel): DesktopEntry {
        const appId = window?.wayland?.appId || window?.lastIpcObject.class || "";
        return appId ? DesktopEntries.heuristicLookup(appId) : null;
    }

    function windowName(window: HyprlandToplevel, application: DesktopEntry): string {
        return window?.title || application?.name || window?.wayland?.appId || window?.lastIpcObject.class
            || qsTr("Untitled window");
    }
}

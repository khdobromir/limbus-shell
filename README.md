# Limbus

Limbus is a theme-independent desktop shell for Hyprland. A 40-logical-pixel primary bar on the left joins the 15-pixel top, right and bottom edges in one continuous frame. The left bar contains the menu, workspaces, focused app and system indicators. The top launcher, left dashboard, right notification center and bottom media center open inward over windows. Solid and Liquid Glass share the same geometry and can follow the active Omarchy palette. See the [architecture and baseline](ARCHITECTURE.md) and the [roadmap](ROADMAP.md).

## Build and check

Use CMake 4.2+, Ninja, Clang with support for `-std=c++26`, Qt 6.8+ with Qt Quick, QML and Wayland, GLib GIO and pkg-config, and Quickshell 0.3.2 with layer-shell support. Build against the same Qt kit used by Quickshell. The validated combination is Qt 6.12.1, Quickshell 0.3.2 and Hyprland 0.57.2.

On Arch-based systems the package set is `clang cmake ninja qt6-base qt6-declarative qt6-wayland quickshell hyprland glib2 pkgconf python`. If any are missing, install the missing packages with `sudo pacman -S --needed <missing-packages>` using the same repositories as the compositor and Quickshell. Building and running Limbus use no elevated privileges or system installation.

```sh
cmake --preset release
cmake --build --preset release
ctest --preset release
```

Use `debug` in all three commands for Debug. CTest uses Quickshell and Python 3 to check geometry, dynamic QML import, weather response validation, launcher ranking and command parsing, theme replacement, supervisor recovery, notification ownership and lifecycle on a private D-Bus, and `qmllint`.

## Run and stop

Run from the repository root in a Hyprland session.

```sh
# Solid with the standalone palette
QML_IMPORT_PATH="$PWD/build/release/qml" quickshell -n -p "$PWD/qml/shell.qml"

# Liquid Glass with live Omarchy colors
LIMBUS_THEME=omarchy LIMBUS_MATERIAL=glass \
  QML_IMPORT_PATH="$PWD/build/release/qml" quickshell -n -p "$PWD/qml/shell.qml"
```

Stop the foreground process with Ctrl+C, or use `quickshell kill -p "$PWD/qml/shell.qml"` from the same session. The absolute configuration path scopes shutdown to Limbus. For a Debug run, use `build/debug/qml`.

Prefix the launch command with any startup settings from the table.

| Setting | Default or accepted values |
| --- | --- |
| `LIMBUS_MATERIAL` | `solid` (default) or `glass` |
| `LIMBUS_PRIMARY_WIDTH` | 40 logical px for the left edge |
| `LIMBUS_THICKNESS`, `LIMBUS_RADIUS` | 15 logical px on the other three edges and a 16 px inner corner radius |
| `LIMBUS_DRAWER_DEPTH`, `LIMBUS_DRAWER_LENGTH` | Size references of 280 logical px inward and 360 px along the edge. Individual sections are sized relative to these values and constrained to the available space. |
| `LIMBUS_EXPAND_MS`, `LIMBUS_COLLAPSE_MS` | 220 and 180 ms for full travel |
| `LIMBUS_HOVER_MS`, `LIMBUS_LEAVE_MS` | 100 ms before expansion and 200 ms before collapse |
| `LIMBUS_ANIMATIONS` | Set to `0` for immediate geometry changes after the hover delays |
| `LIMBUS_GLASS_OPACITY` | 0.85, range 0.1–1 |
| `LIMBUS_GLASS_OUTLINE_OPACITY` | 0.15, range 0–1. Use 0 to hide the outline. |
| `LIMBUS_THEME` | Independent launch defaults to `standalone`. Replacement defaults to `omarchy` and follows the active `colors.toml`. |
| `LIMBUS_CLOCK_FORMAT`, `LIMBUS_TIME_ZONES` | Locale default, `12` or `24`. Optional comma-separated IANA zones, such as `UTC,Asia/Tokyo`. |
| `LIMBUS_WEATHER_LOCATION`, `LIMBUS_WEATHER_UNIT` | Optional latitude,longitude of a chosen location, for example `48.86,2.35`. Default Celsius. Set `F` for Fahrenheit. |
| `LIMBUS_TRAY` | Defaults to `0` for independent development. Set `1` when Limbus should host the tray. Replacement enables it after Omarchy exits. |
| `LIMBUS_NOTIFICATIONS` | Independent mode defaults to `0`. Use `1` to receive notifications when the D-Bus name is free. Replacement defaults to `1`. |
| `LIMBUS_OSD_MS` | 1500 ms after the latest confirmed value, with a 250 ms minimum. |
| `LIMBUS_BRIGHTNESS_POLL` | Set to `1` to read the selected backlight every 3 s for drivers that omit events. This fallback also applies when the event monitor cannot run. |
| `LIMBUS_BACKGROUND`, `LIMBUS_FOREGROUND`, `LIMBUS_ACCENT`, `LIMBUS_MUTED`, `LIMBUS_BORDER` | Standalone palette overrides in `#RRGGBB` form, also used for missing Omarchy colors. |

Restart Limbus to change launch settings. On small outputs the frame fits the available space and the workspace list shows fewer items. The drawer needs enough space for its controls. In Omarchy mode, a palette with valid top-level `background` and `foreground` colors takes precedence and updates all outputs on file changes. Optional colors use the system value when available, then a valid environment override, then a default based on the active background. Omarchy's `muted` tints the primary text color to keep secondary text readable. Limbus keeps the last valid palette through missing or incomplete files and uses the standalone palette until the first valid load. Standalone mode requires only the normal Quickshell dependencies.

### Optional Hyprland blur

Liquid Glass falls back to translucency. On Hyprland 0.57.2, enable `decoration.blur.enabled` and add the rule below to your Lua configuration, then run `hyprctl reload`.

```lua
hl.layer_rule({
    match = { namespace = "^limbus-glass$" },
    blur = true,
    ignore_alpha = 0.01,
})
```

Remove the rule and reload to undo it. Restore the former global blur setting if you changed it. The alpha threshold leaves the transparent center clear. Solid uses `limbus-solid`. Quickshell fixes the namespace when it connects the layer, so switching materials requires relaunching Limbus. [Hyprland layer rules](https://wiki.hypr.land/0.57.0/configuring/core/rules/layer-rules/) · [Quickshell WlrLayershell](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlrLayershell/)

## Workspaces and windows

- Click a workspace in the vertical list or scroll there to step through the existing normal workspaces on that output. An outline marks the active workspace. Bright and muted text distinguish occupied and empty workspaces. Urgency also tints the overflow count when an urgent workspace is outside the visible list.
- The focused output displays the active app icon below its workspaces when a desktop entry supplies one. A dot marks a focused window without an icon. Hover the list to open the drawer inward and see workspace counts and window titles.
- Click a window title to focus it, or click **×** for the application's normal close operation. **↗** selects the window for moving. Click an existing destination in the workspace list to move it without following it. **Cancel** clears the selection. Leaving the drawer also clears it once the drawer closes.
- Hyprland exposes instantiated workspaces, including empty persistent ones. A non-persistent workspace may disappear once empty and inactive. Named workspaces appear alongside numbered ones. A visible special workspace supplies the window list while open and stays outside navigation and move destinations.

## System dashboard

Click the clock, weather or a device indicator to open its page in the left drawer. Hover reopens the last page. Scroll a page to see the rest of its controls. Small outputs can also scroll the indicator strip. The calendar follows the locale’s first day of the week. Click the month label to return to today.

- **Weather** is opt-in. Choose approximate city coordinates in the launch settings. The free Open-Meteo endpoint is for non-commercial use and receives only the chosen coordinates plus ordinary request metadata. One asynchronous forecast refreshes every 45 minutes for all outputs. The drawer shows the last valid data and its age during an outage. [Open-Meteo API](https://open-meteo.com/en/docs) · [Terms and privacy](https://open-meteo.com/en/terms)
- **Audio** shows the PipeWire defaults, device choices and up to 12 playback streams. Scroll the compact output indicator to adjust volume. Its highlight reflects an active capture link from the default, unmuted input.
- **Network and Bluetooth** use NetworkManager and BlueZ. Limbus can connect saved or open Wi-Fi networks and paired Bluetooth devices. Use the settings buttons for credentials or pairing. They open `nm-connection-editor` or a terminal with `nmtui`, and `blueman-manager` or a terminal with `bluetoothctl --agent KeyboardDisplay`. In Bluetooth CLI mode, use `scan on`, `pair <address>` and `scan off` or exit the terminal when finished.
- **Display and power** show the output name and logical size, internal backlight through optional `brightnessctl`, and UPower battery data. Kernel backlight events refresh the shared hardware level used by the dashboard and OSD. Power profiles appear while their service is available. Logind restart and shutdown appear only when permitted without an authentication prompt, and require confirmation. Use the independently managed desktop session for lock and suspend.
- **Tray and keyboard** show the first active item when space permits, with the full tray in a drawer. Right-click a tray item for its menu, or middle-click or scroll when the item supports those actions. Click an individual keyboard layout in its page to cycle that keyboard. Use `hyprctl -j devices` to compare each keyboard’s active keymap.

To check weather with a public test location, run the following command and open the weather indicator. Check the current reading and four daily forecasts, then use Refresh.

```sh
LIMBUS_WEATHER_LOCATION=48.86,2.35 LIMBUS_TIME_ZONES=UTC,Asia/Tokyo \
  QML_IMPORT_PATH="$PWD/build/release/qml" quickshell -n -p "$PWD/qml/shell.qml"
```

With a disposable sink or a harmless adjustment, compare `wpctl get-volume @DEFAULT_AUDIO_SINK@` before and after the slider or scroll. Check the documented device pages using `nmcli device status`, `bluetoothctl devices Paired`, `brightnessctl -c backlight -m` and `upower -d` where installed. Use `busctl --user status org.kde.StatusNotifierWatcher` to identify the tray owner before and after an attended handoff. Verify restart and shutdown by opening and cancelling the confirmation.

## Media center

Click the left media indicator to open or close the bottom drawer. The bottom marker also opens on hover. The drawer shows the selected player’s metadata, playback state and time, and offers controls according to the player’s MPRIS capabilities. Scroll for shuffle, repeat, player selection and output volume. **Auto** keeps a playing player selected and changes player when the selection stops playing and another player is active. Selecting a player explicitly keeps it selected until it leaves or you return to Auto.

Use disposable playback to check both external state updates and the drawer’s play/pause and seek. If installed, `playerctl -l` lists the MPRIS players and `playerctl -p <disposable-player> status` reads the playback state. Compare `hyprctl -j monitors` with the drawer open and closed. [MPRIS specification](https://specifications.freedesktop.org/mpris/latest/)

The native Spotify app works through MPRIS when it publishes a player. A Spotify Connect adapter is deferred. Omarchy Spotify Core documents a versioned socket with device-bound commands, reconciliation and cooldown state. The existing subscriber is coupled to the Omarchy widget. A Limbus adapter needs its own revision, pending-command and target-lifetime validation before offering remote controls. [Omarchy Spotify IPC v1](https://github.com/khdobromir/omarchy-spotify#ipc-v1)

## Launcher and search

Click the menu icon on the left or the top chevron. Type an application name, keyword, window title, application name or workspace. Use Up and Down to select, Enter or click to activate, and Escape to dismiss. Click outside the frame or switch workspaces to release launcher focus. With an empty query, the main menu gives access to the dashboard, media center, network settings and power actions. Log out is available in independent mode and requires confirmation.

Start the query with `>` for explicit command mode. Enter or **Run** starts the named program. Use double quotes around arguments containing spaces. Pipes, redirects and variable expansions are passed as literal arguments. Terminal desktop entries use the system's configured terminal launcher. On Arch, `xdg-terminal-exec` with an available terminal provides that integration.

Use the same absolute configuration path as the launch command. Open and toggle select the compositor’s focused output. They return its name when the launcher opens. Close returns the name of the output it closed. An empty response means there is no launcher open after the operation.

```sh
quickshell ipc -p "$PWD/qml/shell.qml" call launcher open
quickshell ipc -p "$PWD/qml/shell.qml" call launcher toggle
quickshell ipc -p "$PWD/qml/shell.qml" call launcher close
```

Example Hyprland 0.57 Lua binding. Adjust the configuration path and choose an unused shortcut.

```lua
hl.bind("SUPER + SHIFT + SPACE",
    hl.dsp.exec_cmd([[quickshell ipc -p "$HOME/programming/projects/limbus-shell/qml/shell.qml" call launcher toggle]]))
```

For manual acceptance, open a disposable terminal named `Limbus workspace test`, put it on another workspace, and focus it from launcher search. Compare `hyprctl -j activewindow` and `hyprctl -j monitors`. Type `> /usr/bin/true` and press Enter to check command mode. Check normal typing after Escape, mouse clicks through the clear center and the output selected by IPC on a second monitor.

## Notifications and levels

Click the bell in the primary bar or hover the right-edge marker. The center keeps up to 48 notifications in memory, including expired and dismissed history. Active entries offer application actions and explicit dismissal. Clear all removes history and closes active notifications. Do Not Disturb suppresses every banner, including critical notifications, while the service continues receiving notifications. The center gives critical notifications the urgent color. Opening the center marks the current history read.

The Quickshell server leaves an existing D-Bus owner in place. If the owner exits, the server can take the name. The bar indicates when the service is unavailable. The hidden replacement preflight leaves notification and tray ownership untouched. Ending a normal run releases the notification name with the process.

A new notification can expand the right edge of the focused output for five seconds. Hovering extends the presentation until the pointer leaves. A notification's own expiration or closure also ends its banner. The bottom OSD shows changes to the default output volume and mute, the default microphone mute and the internal backlight. Both transient presentations use the existing frame and yield to explicit drawers and native tray menus. Rapid level changes update one OSD.

The center uses system icon theme names and displays plain text. It keeps up to 100 characters for the application, 240 for the summary, 2,000 for the body, and six actions. Arbitrary image files and links are ignored. Inline pixel attachments and oversized incoming text are reduced to bounded history text and expired promptly because the native API cannot drop their buffers independently. Notification actions only run while the original notification is active. The native API exposes replacement via property changes, so an identical replacement can keep the earlier expiration deadline.

The backlight monitor uses the kernel backlight uevents delivered via `udevadm` and reads `actual_brightness` asynchronously. The fallback reads every three seconds while a device is selected. `brightnessctl` discovers the device and applies writes with the user's existing permissions.

For an attended smoke test, run these commands inside a disposable Hyprland session with its own D-Bus and optional test PipeWire sink.

```sh
LIMBUS_NOTIFICATIONS=1 QML_IMPORT_PATH="$PWD/build/release/qml" \
  quickshell -n -p "$PWD/qml/shell.qml"

# From another terminal in the same disposable session
busctl --user status org.freedesktop.Notifications
notify-send -a 'Limbus check' -i utilities-terminal -t 8000 'Notification check' 'Plain text'
notify-send -a 'Limbus check' -A open=Open 'Choose an action'
wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.55
brightnessctl -c backlight -m
hyprctl -j monitors
quickshell ipc -p "$PWD/qml/shell.qml" call launcher open
```

Check DND, dismissal and expiry in the center. With the launcher open, repeat notification delivery and the test sink adjustment and verify that it retains focus. For hardware brightness acceptance, adjust the level with the usual key and compare the display page and bottom OSD. Compare reservations before and during the interactions. Attended replacement and restoration use the procedure below.

## Temporarily replace Omarchy Shell

From an independent terminal inside the unlocked Hyprland session, build Limbus and stop any independent Limbus instance. Run the replacement supervisor with Python 3 available.

```sh
scripts/replace-omarchy
```

The supervisor checks the Hyprland instance and Wayland display, starts Limbus with hidden surfaces to validate the configuration and imports, and records the original state in `$XDG_RUNTIME_DIR`. It accepts the inspected Omarchy launcher shipped with Omarchy `4.6.0.r8716.g6501897` and verifies the running shell belongs to it. Registry candidates and launchers must belong to both the selected Wayland display and the Hyprland session. An unknown launcher, ambiguous process state, or an active or pending lock stops the handoff. Once Omarchy has exited, the supervisor checks that Limbus stays up and that each output has its visual layer and expected edge reservations. Hidden preflight leaves system widgets and tray ownership disabled. The live instance enables the tray after the previous shell exits.

Press Ctrl+C from the supervisor's terminal to exit and restore Omarchy. A clean Limbus exit, unexpected exit, SIGTERM, SIGHUP, or startup failure also triggers restoration. If Omarchy was originally running, recovery clears the record only after the session's Omarchy instance confirms `shell desktopReady`, including when it is already registered. Otherwise the record remains available for another recovery attempt. If Omarchy was already stopped, it stays stopped.

Replacement is an attended experiment. Services hosted inside Omarchy Shell, including its lock screen, idle lock integration, notifications, polkit agent, wallpaper and shell shortcuts, are unavailable during handoff. Exit replacement before locking or suspending. Independently running session services continue under their own supervisors. Persistent replacement requires the essential session services in the [roadmap](ROADMAP.md).

If the supervisor was force-killed or restoration failed, run this from another terminal in the same session.

```sh
scripts/replace-omarchy --recover
```

From a TTY, use `hyprctl -j instances` to identify the original running compositor. Then run the same command from the repository with `HYPRLAND_INSTANCE_SIGNATURE=<instance>` and the session's `XDG_RUNTIME_DIR` (usually `/run/user/$(id -u)`). Recovery uses the target display and original state in the runtime record. It refuses while a replacement supervisor still owns the session. A complete session failure requires logging in again. A force-kill during startup can leave an unrecorded Limbus instance. From the original Wayland session, use `quickshell list -j -p "$PWD/qml/shell.qml"` to identify that checkout's instance, then `quickshell kill -i <exact-Limbus-instance-id>` if needed. Retry recovery after it exits.

### Optional Hyprland appearance

On Hyprland 0.57.2 in Lua mode, preview smaller inner gaps and a flush frame. The first command saves the four current runtime values, including any previous overrides. The second restores them. A compositor reload discards the preview and reloads the configuration on disk.

```sh
hyprctl eval '
  limbus_appearance_preview = limbus_appearance_preview or {
    ["general.gaps_out"] = hl.get_config("general.gaps_out"),
    ["general.gaps_in"] = hl.get_config("general.gaps_in"),
    ["general.border_size"] = hl.get_config("general.border_size"),
    ["decoration.rounding"] = hl.get_config("decoration.rounding"),
  }
  hl.config({general={gaps_out=0,gaps_in=4,border_size=0},decoration={rounding=0}})
'
# Restore
hyprctl eval 'if limbus_appearance_preview then hl.config(limbus_appearance_preview) limbus_appearance_preview = nil end'
```

### Manual acceptance

1. With two tiled windows open, capture `hyprctl -j monitors` and `hyprctl -j clients`. Launch Limbus and check the flush frame, continuous corners, and the 40 px left bar with three 15 px edges. On an otherwise unreserved output, `reserved` reads `[40,15,15,15]` in left, top, right, bottom order. With an existing bar, compare against the pre-launch baseline. Restart with `LIMBUS_PRIMARY_WIDTH=48` to check the left edge independently.
2. Hover the workspace and system indicator strips. Move right into the workspace drawer and onto a curved shoulder. Leave, then return while it is closing. The same section should resume opening without a jump. Check that text and controls stay within the flat part of the expanding contour.
3. Move between the workspace, dashboard and media activation bands. The old section should retreat as the new one opens. Sweep across the bands without pausing, then stop on one and check that only the final section stays open.
4. Compare reservation and tiled window geometry before, during and after a transition. Click a window in the transparent center and in the area an expanded section has just vacated. Check that the application keeps keyboard focus during hover. Enter true fullscreen to check stacking. Stop Limbus and verify that the pre-launch reservation returns.
5. Repeat with `LIMBUS_MATERIAL=glass`. With the optional rule, open a section over a patterned window and check that the exposed center stays clear.
6. Follow [Omarchy theme switching](#omarchy-theme-switching) in an independent launch and during an attended replacement.
7. With two disposable windows and two existing workspaces, switch by clicking, scrolling and using a compositor shortcut. Focus one window from the list, move it with **↗**, then close it with **×** in the destination. Compare `hyprctl -j activeworkspace` and `hyprctl -j clients`. Verify the frame remains on the empty workspace. With two outputs, switch each independently and confirm title changes follow focus.
8. For explicit replacement acceptance, run `scripts/replace-omarchy` from an independent terminal. Compare `hyprctl -j layers` and `hyprctl -j monitors` with the initial state. Press Ctrl+C and confirm the Omarchy bar is back and `omarchy-shell shell desktopReady` returns `true`.

Each indicator group sits in a permanent activation band. Each expanding or collapsing section contributes up to 16 rectangles to the input mask, including its curved shoulders. Pointer input can extend slightly beyond the visible curve at the band boundaries. Decorative stretches of the frame pass input through. The compositor owns blur and fullscreen stacking.

On Hyprland 0.57.2 with `input.follow_mouse = 0`, crossing from Limbus into an unfocused window can leave pointer focus on the layer. The section may stay open until the compositor sends another pointer event. Mode 2 delivers pointer transitions while keeping keyboard focus separate. See the [Hyprland focus options](https://wiki.hypr.land/0.57.0/configuring/core/config-options/#follow-mouse).

### Omarchy theme switching

Record the current theme with `cat ~/.local/state/omarchy/current/theme.name`. Launch independently with `LIMBUS_THEME=omarchy`, or start an attended replacement with `scripts/replace-omarchy`. From a second terminal in the same session, choose an installed light and dark theme using `omarchy theme list`.

```sh
omarchy theme set "Catppuccin Latte"
omarchy theme set "Tokyo Night"
```

Inspect the frame and an open drawer after each switch. Check every output while Limbus stays running and confirm that the reservation is unchanged. Set the recorded theme again when finished. During replacement, the CLI writes the palette even with Omarchy Shell stopped. Omarchy's own palette and wallpaper transitions use its Shell IPC.

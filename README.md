# Limbus

Limbus is a theme-independent desktop shell for Hyprland. The Stage 02 prototype draws a thin continuous frame with a hover demonstration on each edge, fixed workspace reservation, and Solid and Liquid Glass materials. See the [architecture and baseline](ARCHITECTURE.md) and the [roadmap](ROADMAP.md).

## Build and check

Use CMake 4.2+, Ninja, Clang with support for `-std=c++26`, Qt 6.8+ with Qt Quick, QML and Wayland, and Quickshell 0.3.2 with layer-shell support. Build against the same Qt kit used by Quickshell. The validated combination is Qt 6.12.1, Quickshell 0.3.2 and Hyprland 0.57.2.

On Arch-based systems the package set is `clang cmake ninja qt6-base qt6-declarative qt6-wayland quickshell hyprland`. If any are missing, install the missing packages with `sudo pacman -S --needed <missing-packages>` using the same repositories as the compositor and Quickshell. Building and running Limbus use no elevated privileges or system installation.

```sh
cmake --preset release
cmake --build --preset release
ctest --preset release
```

Use `debug` in all three commands for Debug. CTest checks geometry and dynamic QML import, then lints the prototype with `qmllint`.

## Run and stop

Run the prototype from the repository root in a Hyprland session.

```sh
QML_IMPORT_PATH="$PWD/build/release/qml" quickshell -n -p "$PWD/qml/shell.qml"
```

Stop the foreground process with Ctrl+C, or use `quickshell kill -p "$PWD/qml/shell.qml"` from the same session. The absolute configuration path scopes shutdown to Limbus. For a Debug run, use `build/debug/qml`.

Prefix the launch command with any startup settings from the table.

| Setting | Default or accepted values |
| --- | --- |
| `LIMBUS_MATERIAL` | `solid` (default) or `glass` |
| `LIMBUS_THICKNESS`, `LIMBUS_RADIUS` | 15 and 16 logical px |
| `LIMBUS_DRAWER_DEPTH`, `LIMBUS_DRAWER_LENGTH` | 280 logical px measured from the screen edge and 360 px along it. Each section is centered and clamped to the available space. |
| `LIMBUS_GLASS_OPACITY` | 0.72, range 0.1–1 |
| `LIMBUS_THEME` | Standalone by default. Set to `omarchy` to read the active Omarchy palette once at startup. |
| `LIMBUS_BACKGROUND`, `LIMBUS_FOREGROUND`, `LIMBUS_ACCENT`, `LIMBUS_MUTED`, `LIMBUS_BORDER` | Standalone palette overrides in `#RRGGBB` form, also used for missing Omarchy colors. |

For example, prefix the command with `LIMBUS_THEME=omarchy LIMBUS_MATERIAL=glass`. Restart Limbus to apply changes. Open and close delays are 100 and 200 ms, with a 220 ms reversible transition.

### Optional Hyprland blur

Liquid Glass remains translucent with the default compositor configuration. On Hyprland 0.57, enable global decoration blur and add the rule below to your Lua configuration, then reload it.

```lua
hl.layer_rule({
    match = { namespace = "^limbus-glass$" },
    blur = true,
    ignore_alpha = 0.01,
})
```

Remove the rule and reload to undo it. The alpha threshold leaves the transparent center clear. Solid uses its own layer namespace.

### Manual acceptance

1. With two tiled windows open, capture `hyprctl -j monitors` and `hyprctl -j clients`. Launch Limbus and verify that the 15-logical-pixel frame is flush with all four edges and continuous at the corners. On an otherwise unreserved output, `reserved` reads `[15,15,15,15]`. With an existing bar, compare against the pre-launch baseline.
2. Hover the marker at the center of each edge. Move into the expanded section, then across one of its curved shoulders. Leave and re-enter while it is closing to check reversal. Compare the monitor reservation and the tiled window positions and sizes before and during expansion.
3. Click a window in the transparent center and check that opening a section leaves keyboard focus with the application. Enter true fullscreen and check stacking. Stop Limbus and verify that the pre-launch reservation returns.
4. Repeat with `LIMBUS_MATERIAL=glass`. With the optional rule, open the section over a patterned window and check that the exposed center stays clear. On multiple outputs, verify that each frame and its markers follow the local geometry when the mode, scale or rotation changes.

The four center bands activate their sections on hover. The open section adds up to 16 rectangular bands to the input mask, covering both curved shoulders. Pointer input can extend slightly beyond the visible curve at the band boundaries. The decorative stretches of the frame pass input through. The compositor owns blur and fullscreen stacking.

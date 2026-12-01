# Limbus

Limbus is a theme-independent desktop shell for Hyprland. The Stage 03 prototype draws a thin continuous frame with five expandable hover sections, fixed workspace reservation, and Solid and Liquid Glass materials. See the [architecture and baseline](ARCHITECTURE.md) and the [roadmap](ROADMAP.md).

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
| `LIMBUS_DRAWER_DEPTH`, `LIMBUS_DRAWER_LENGTH` | Demo size references of 280 logical px inward and 360 px along the edge. Individual sections are sized relative to these values and constrained to the available space. |
| `LIMBUS_EXPAND_MS`, `LIMBUS_COLLAPSE_MS` | 220 and 180 ms for full travel |
| `LIMBUS_HOVER_MS`, `LIMBUS_LEAVE_MS` | 100 ms before expansion and 200 ms before collapse |
| `LIMBUS_ANIMATIONS` | Set to `0` for immediate geometry changes after the hover delays |
| `LIMBUS_GLASS_OPACITY` | 0.72, range 0.1–1 |
| `LIMBUS_THEME` | Standalone by default. Set to `omarchy` to read the active Omarchy palette once at startup. |
| `LIMBUS_BACKGROUND`, `LIMBUS_FOREGROUND`, `LIMBUS_ACCENT`, `LIMBUS_MUTED`, `LIMBUS_BORDER` | Standalone palette overrides in `#RRGGBB` form, also used for missing Omarchy colors. |

For example, prefix the command with `LIMBUS_THEME=omarchy LIMBUS_MATERIAL=glass`. Restart Limbus to apply changes.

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
2. Hover all five markers, including both on the top edge. Move inside a section and onto a curved shoulder. Leave, then return while it is closing. The same section should resume opening without a jump.
3. Move between the two top markers and then to a different edge. The old section should retreat as the new one opens. Sweep across the markers without pausing, then stop on one and check that only the final section stays open.
4. Compare reservation and tiled window geometry before, during and after a transition. Click a window in the transparent center and in the area an expanded section has just vacated. Check that the application keeps keyboard focus during hover. Enter true fullscreen to check stacking. Stop Limbus and verify that the pre-launch reservation returns.
5. Repeat with `LIMBUS_MATERIAL=glass`. With the optional rule, open a section over a patterned window and check that the exposed center stays clear.

Each marker indicates a permanent activation band. Each expanding or collapsing section contributes up to 16 rectangles to the input mask, including its curved shoulders. Pointer input can extend slightly beyond the visible curve at the band boundaries. Decorative stretches of the frame pass input through. The compositor owns blur and fullscreen stacking.

On Hyprland 0.57.2 with `input.follow_mouse = 0`, crossing from Limbus into an unfocused window can leave pointer focus on the layer. The section may stay open until the compositor sends another pointer event. Mode 2 delivers pointer transitions while keeping keyboard focus separate. See the [Hyprland focus options](https://wiki.hypr.land/0.57.0/configuring/core/config-options/#follow-mouse).

# Stage 01 architecture

- `Limbus.Core` is a local Qt QML plugin. Its C++ value type clamps frame and drawer geometry in logical pixels. The QML view draws one odd-even Qt Quick Shape and handles hover with two one-shot timers. Reversing the target reuses the current animated value. A Quickshell `Variants` delegate creates one frame per screen in a single process.
- Quickshell maps one four-anchor, non-reserving top layer for rendering. Four transparent 1×1 bottom layers reserve fixed edges through the layer-shell single-anchor rule. The visual layer publishes a `Region` only for the drawer's flat central band, whose width follows the rendered tip. All layers disable keyboard interactivity.
- One full-output buffer keeps rounded corners, the drawer and glass alpha continuous, including with fractional scale. Compact edge surfaces could materially reduce buffer size and animation damage, but would need exact ownership of the corner pixels and expanding left edge, matched scale rounding, and separate sizing to keep the frame's reservation fixed. At 1920×1080, one RGBA8 visual buffer is about 7.9 MiB before buffering, driver allocations or compositor targets. Each output adds its own visual buffer. Hyprland's optional alpha-filtered blur composes only where the frame is visible, while its render cost remains compositor-dependent.
- The standalone adapter supplies launch settings and palette defaults. Its opt-in Omarchy adapter reads the top-level hex color keys from `~/.local/state/omarchy/current/theme/colors.toml`, the same file used by the installed shell. Missing colors fall back independently.
- The installed Omarchy shell loads manifest-defined QML entries via Qt's component loader. A host Qt engine can load a compiled module on its import path, as verified with standalone Quickshell. The inspected Omarchy manifest/launcher has no documented way to add a plugin-private native import path. An externally provisioned import path and a compatible Qt kit are plausible for an in-process probe. No such host integration was exercised.

The implementation uses [Qt's generated QML plugins](https://doc.qt.io/qt-6/qt-add-qml-module.html) and [Qt Quick Shapes](https://doc.qt.io/qt-6/qtquick-shapes-qmlmodule.html). The [Quickshell layer-shell API](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlrLayershell/) and [Hyprland layer-rule API](https://wiki.hypr.land/0.57.0/configuring/core/rules/layer-rules/) were checked against installed types and Hyprland 0.57.2 source. [Caelestia](https://github.com/caelestia-dots/shell/tree/main/modules/drawers) provided a reference for separating visual and reservation layers and hosting native types.

## Validated environment

Omarchy `4.0.0.r8611.g534b717-1`, Hyprland 0.57.2, Quickshell 0.3.2 revision `2b4501a`, Qt 6.12.1, CMake 4.5.1, Ninja 1.13.2. Clang 23.1.5 compiled with `-std=c++26`. GCC 16.2.1 also accepted that mode. Both advertise pack indexing, expression messages for `static_assert` and structured binding packs. Native code needs no compiler-specific extensions. Qt development files for Core, QML, Quick, Shapes and Wayland were present. Qt Quick uses RHI on Linux with OpenGL or Vulkan and has a software adaptation. The baseline confirmed hardware OpenGL on AMD Radeon Renoir. Vulkan and software rendering were not exercised. Optional Vulkan development headers were absent.

In an isolated nested Hyprland, one 1920×1080 output at scale 1⅓ and 60 Hz verified continuity, hover and reversal, fixed reservation with two tiled clients, click-through, keyboard focus, fullscreen, both materials and cleanup. Two same-scale virtual outputs independently reserved 24 px on all four sides. The Glass capture preserved the exposed center while filtering the pattern beneath the drawer. The opt-in adapter rendered the installed Omarchy background color.

## Release baseline

Measurements use the same isolated test output, two static tiled windows, and the same pointer path for 25 cycles per material. Glass uses compositor blur with size 6 and two passes. The Limbus process and the nested Hyprland were sampled separately. Startup is time to mapped visual layer with four reservations. Memory comes from `smaps_rollup`, and CPU from process CPU-time deltas expressed as a percentage of one logical CPU.

| Metric | Solid | Liquid Glass with blur |
| --- | ---: | ---: |
| Warm startup, median of three launches | 0.187 s | 0.188 s |
| Idle, after 5 s warm-up | 60.01 s | 60.01 s |
| Idle RSS / PSS at end | 165.15 / 73.31 MiB | 165.54 / 73.88 MiB |
| Idle CPU / GPU gfx | 0.00% / 0.00% | 0.00% / 0.00% |
| 25 cycles, average CPU / GPU gfx | 2.91% / 0.262% | 3.22% / 0.317% |
| RSS / PSS five seconds after cycles | 162.82 / 70.78 MiB | 163.39 / 71.43 MiB |
| Nested Hyprland CPU / GPU gfx during cycles | 1.88% / 4.03% | 2.19% / 9.45% |
| Wayland callback interval, median / p95 | 16.66 / 17.03 ms | 16.67 / 16.86 ms |

GPU gfx is engine busy time from per-process DRM fdinfo. The 60 s no-Limbus idle baseline for nested Hyprland was 0.017% CPU and 0.00% gfx. Its measured CPU and gfx activity rounded to zero with either Limbus material idle. Each 25-cycle workload took 22.37 s and ended with lower process memory than before the cycles. This is a short-run observation.

Callback intervals come from 84 intervals per material across six transitions in a separate trace. No callbacks were observed in the settled idle portion of either trace. These callbacks are a rendering cadence proxy. Display presentation and physical refresh beyond the test's virtual 60 Hz output were outside the measurement.

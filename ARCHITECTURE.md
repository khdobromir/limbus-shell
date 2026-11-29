# Limbus architecture

- `Limbus.Core` is a local Qt QML plugin. Its C++ value type clamps the shared frame and each centered edge section in logical coordinates. One orientation mapping builds the four sides of the closed contour. Each shoulder uses three cubic Bézier segments with continuous curvature and zero curvature where it meets a straight edge. QML draws one odd-even Qt Quick Shape with CurveRenderer. Each output has four hover bands and one reversible transition, driven by the existing two one-shot timers. Quickshell owns the output lifecycle through `Variants`.
- Quickshell maps one four-anchor, non-reserving top layer for rendering. Four transparent 1×1 bottom layers reserve the effective collapsed thickness through the layer-shell single-anchor rule. The visual layer publishes a `Region` containing the four activation bands and up to 16 nested rectangles for a single expanding section. The rectangles sample the same Bézier profile at the deeper end of each band and round out to logical pixels. This covers the visible shoulders and can take input up to one band into the clear area along the edge. The mask follows the animation. All layers disable keyboard interactivity.
- One full-output buffer keeps rounded corners, the drawer and glass alpha continuous, including with fractional scale. Compact edge surfaces could materially reduce buffer size and animation damage, but would need exact ownership of the corner pixels and expanding edges, matched scale rounding, and separate sizing to keep the frame's reservation fixed. At 1920×1080, one RGBA8 visual buffer is about 7.9 MiB before buffering, driver allocations or compositor targets. Each output adds its own visual buffer. Hyprland's optional alpha-filtered blur composes only where the frame is visible, while its render cost remains compositor-dependent.
- The standalone adapter supplies launch settings and palette defaults. Its opt-in Omarchy adapter reads the top-level hex color keys from `~/.local/state/omarchy/current/theme/colors.toml`, the same file used by the installed shell. Missing colors fall back independently.
- The installed Omarchy shell loads manifest-defined QML entries via Qt's component loader. A host Qt engine can load a compiled module on its import path, as verified with standalone Quickshell. The inspected Omarchy manifest/launcher has no documented way to add a plugin-private native import path. An externally provisioned import path and a compatible Qt kit are plausible for an in-process probe. No such host integration was exercised.

The implementation uses [Qt's generated QML plugins](https://doc.qt.io/qt-6/qt-add-qml-module.html) and [Qt Quick Shapes](https://doc.qt.io/qt-6/qtquick-shapes-qmlmodule.html). The [Quickshell layer-shell API](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlrLayershell/) and [Hyprland layer-rule API](https://wiki.hypr.land/0.57.0/configuring/core/rules/layer-rules/) were checked against installed types and Hyprland 0.57.2 source. [Caelestia](https://github.com/caelestia-dots/shell/tree/main/modules/drawers) provided a reference for separating visual and reservation layers and hosting native types.

## Stage 01 validated environment

Omarchy `4.0.0.r8611.g534b717-1`, Hyprland 0.57.2, Quickshell 0.3.2 revision `2b4501a`, Qt 6.12.1, CMake 4.5.1, Ninja 1.13.2. Clang 23.1.5 compiled with `-std=c++26`. GCC 16.2.1 also accepted that mode. Both advertise pack indexing, expression messages for `static_assert` and structured binding packs. Native code needs no compiler-specific extensions. Qt development files for Core, QML, Quick, Shapes and Wayland were present. Qt Quick uses RHI on Linux with OpenGL or Vulkan and has a software adaptation. The baseline confirmed hardware OpenGL on AMD Radeon Renoir. Vulkan and software rendering were not exercised. Optional Vulkan development headers were absent.

In an isolated nested Hyprland, one 1920×1080 output at scale 1⅓ and 60 Hz verified continuity, hover and reversal, fixed reservation with two tiled clients, click-through, keyboard focus, fullscreen, both materials and cleanup. Two same-scale virtual outputs independently reserved 24 px on all four sides. The Glass capture preserved the exposed center while filtering the pattern beneath the drawer. The opt-in adapter rendered the installed Omarchy background color.

## Stage 01 Release baseline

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

## Stage 02 verification

On headless Sway, the 15 px frame and all four hover sections were exercised in Solid and Liquid Glass. Moving over the shoulders kept each section open, the clear center passed clicks through, and two tiled clients kept their geometry and focus during hover. Exiting restored the initial layout. A second virtual output at 900×1200 and scale 1.5 opened independently and remained usable after switching to 1080×720 at scale 1.2. Stage 02 fullscreen stacking and blur on Hyprland remain manual acceptance checks.

### Release comparison

Release builds of Stage 01 (`da7b771`) and Stage 02 used the same two tiled clients on headless Sway 1.12, 1920×1080 at scale 1⅓ and 60 Hz, with Qt 6.12.1, Quickshell 0.3.2 and llvmpipe OpenGL. Glass used translucency without compositor blur. Idle samples ran for 30 seconds after five seconds of warm-up. The animation workload used ten left-edge hover cycles.

| Metric | Solid, Stage 01 → 02 | Glass, Stage 01 → 02 |
| --- | ---: | ---: |
| Idle CPU, share of one logical CPU | 0.00% → 0.00% | 0.00% → 0.00% |
| Idle PSS | 216.96 → 218.04 MiB | 227.39 → 219.77 MiB |
| CPU during hover cycles | 53.08% → 52.42% | 57.44% → 57.01% |
| Median Wayland callback interval during animation | 19.32 → 19.34 ms | 19.41 → 19.37 ms |

A separate three-cycle trace per build showed zero visual-layer callbacks in the final two idle seconds and no exclusive-zone changes during interaction. The Stage 02 animation published 67 visual-layer masks including initial setup, up from 61. The compositor region had at most 36 rectangles after Qt decomposed the union. Callback timing measures rendering cadence under this software renderer. The Stage 01 Hyprland table above captures a different environment with hardware OpenGL.

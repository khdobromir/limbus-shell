# Limbus architecture

- `Limbus.Core` is a local Qt QML plugin. Its C++ layout takes four independent edge thicknesses and fits opposite edges to each output axis, leaving a clear opening. Neighboring edge thicknesses determine each organic corner and the usable span between corner tangents. The layout fits sections between neighboring centers and limits expansion by the diagonals and midlines of the inner opening. One orientation mapping builds the contour, bounds and input rectangles. Each shoulder uses three cubic Bézier segments with continuous curvature and zero curvature where it meets a straight edge. QML draws one odd-even Qt Quick Shape with CurveRenderer.
- Quickshell owns the output lifecycle through `Variants`. Each `FrameView` has one hover handler, one target and two one-shot timers. Changing targets starts the new section and reverses the old one from their current progress. Interruption shortens travel time in proportion to the remaining distance. One shared configuration supplies timing and geometry. Changes retime active motion from its current progress.
- A declarative `FrameSection` has a stable ID, an edge, a normalized center, and expanded dimensions. The workspace section occupies the upper part of the left edge. Its collapsed column shares the activation bounds. Its expanded lists appear inside the contour, to the right of that column. The lists load during expansion and are clipped to the changing flat part of the contour.
- Quickshell maps one four-anchor, non-reserving top layer for rendering. Four transparent 1×1 bottom layers reserve their own effective collapsed thickness through the layer-shell single-anchor rule. An edge with zero effective thickness stays hidden. The visual layer publishes a `Region` containing the activation bands and up to 16 nested rectangles per moving or open section. The same rectangles drive hover hit-testing. They sample the Bézier profile at the deeper end of each band and round out to logical pixels, extending input up to one band beyond a shoulder. Reservations and ordinary hover drawers use no keyboard interactivity. The visual layer requests on-demand keyboard interactivity and a Hyprland focus grab for the lifetime of an explicitly opened launcher or settings panel. Root routing closes the former explicit upper panel before opening another output. The same section target releases focus on dismissal, activation, geometry loss or output removal.
- One full-output buffer keeps rounded corners, the drawer and glass alpha continuous, including with fractional scale. Compact edge surfaces could materially reduce buffer size and animation damage, but would need exact ownership of the corner pixels and expanding edges, matched scale rounding, and separate sizing to keep the frame's reservation fixed. At 1920×1080, one RGBA8 visual buffer is about 7.9 MiB before buffering, driver allocations or compositor targets. Each output adds its own visual buffer. Hyprland's optional alpha-filtered blur composes only where the frame is visible, while its render cost remains compositor-dependent.
- One QML `VisualStyle` in `ShellRoot` provides material, semantic colors, the system UI font, spacing and radius to all outputs. It derives control states from the same palette used by the frame. Solid and Glass use the same path. The startup material choice determines the layer namespace, fill alpha and whether the path draws an outline.
- One native `Configuration` reads and validates the user JSON on a worker and publishes requested and effective values. Filesystem events coalesce and reattach watches to the current file and ancestors before reading. Saves compare the disk snapshot before atomically committing with `QSaveFile`, retain unknown JSON keys, and serialize Limbus writers. External editors have a small race between that final comparison and rename. The runtime keeps the last valid data after invalid edits. Initial loading precedes surface mapping and service ownership. Hidden preflight reads configuration without enabling UI, network weather, notifications or tray ownership.
- The upper drawer loads the settings form only while open. Draft changes are local until Apply. The visual layer reads material from the launch snapshot because layer-shell namespaces are immutable. Service ownership also stays fixed until restart. Left-bar priority selection renders one delegate per available widget. Displaced optional items are created on demand in the dashboard.
- The Omarchy adapter loads the top-level colors via asynchronous `FileView` reads. It watches both the file and the theme directory entry, reattaching after file, directory or symlink replacement. Each change invalidates any queued result and only a valid palette is published. Independent launches opt in. Replacement defaults to inheritance when the configuration has no explicit theme selection. `VisualStyle` derives fallback foregrounds from sRGB relative luminance and uses an expressly supplied foreground as-is. The 4.5:1 fallback target applies to the opaque background. Glass text contrast also depends on the compositor backdrop.
- The shared Hyprland adapter uses Quickshell workspace and toplevel models, including each workspace's native incremental window model. Native event bindings supply identity, title, focus, urgency and membership. It refreshes snapshots on the specific events needed for application and window-state fields. Each output binds to its own monitor and activation geometry. Window actions use exact addresses or the Wayland toplevel handle. Lua actions resolve both the current window and workspace before dispatch.
- A shared `SystemState` is created only for a mapped launch. It binds to Quickshell's native PipeWire, NetworkManager, Bluetooth, UPower and optional SystemTray services. The left dashboard creates only the current page. Wireless scanning is shared and scoped to open network pages. Hyprland layout events refresh one keyboard snapshot. A shared Qt network client keeps one in-memory forecast, bounds response size and request time, and backs off after failures.
- The bottom media center uses one shared Quickshell MPRIS selection. An explicit opening pins the current morph target until dismissal. Visible playback time samples Quickshell's native position at one second while playing. Each seek gesture retains the player object and the track's opaque ID. Artwork loads asynchronously at bounded dimensions in the open drawer.
- Launcher search ranks up to 40 results from a shared asynchronous application catalog and the existing Hyprland toplevel model. The installed Quickshell DesktopEntry API is used for window icons and metadata. Application discovery and launch use GIO so desktop visibility, terminal, TryExec and D-Bus activation semantics follow the system implementation. Explicit command mode passes an argument vector directly to QProcess.
- One opt-in Quickshell notification server feeds bounded, in-memory history and DND shared by every output. An asynchronous Qt D-Bus watcher verifies the real owner. The server leaves existing owners in place. The right edge shows the center or a short banner, and the bottom media section reuses its contour for passive level OSD. A temporary reveal never changes the reservations. Hover holds a banner and pauses its ordinary expiration deadline, while D-Bus closure remains authoritative. Capacity pressure discards completed entries before ordinary and then critical active entries. OSD content adds no pointer input region.
- The shared system state uses the existing PipeWire defaults and tracks changes to the ready device identity. A kernel backlight event triggers an asynchronous sysfs read of the actual level. Discovery and reconnect establish a baseline before announcing a change.
- The optional foreground replacement supervisor lives outside rendering. It validates hidden Limbus startup, scopes registry candidates and launchers to the selected display and Hyprland session, checks the known launcher, and uses a clean Quickshell IPC exit. It checks compositor layers by Limbus PID and compares each edge with the baseline taken after Omarchy stops. A runtime lock and recovery record scope handoff and restoration to one session. An originally active Omarchy instance must confirm `desktopReady` before the recovery record is cleared.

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

## Stage 03 focused comparison

On nested Hyprland, both materials passed open, close, reversal, same-edge and cross-edge switching, rapid traversal, shoulder hover and click-through checks. The two tiled clients kept their geometry and the layer preserved keyboard focus during hover. A temporary tap handler verified pointer delivery to loaded content. In Glass, blur softened the pattern underneath the drawer while the exposed center remained clear.

Release builds of Stage 02 (`a5bc7bc`) and Stage 03 ran on one 1024×768, scale-1, 60 Hz virtual output in nested Hyprland 0.57.2 with AMD Renoir OpenGL. Two tiled test clients remained static. Each run used 30 seconds of idle sampling and 12 hover cycles on the same 320×190 left section. Glass enabled compositor blur with size 6 and two passes.

| Metric | Solid 02 → 03 | Glass 02 → 03 |
| --- | ---: | ---: |
| Idle CPU, one logical core | 0.03% → 0.00% | 0.00% → 0.00% |
| Idle PSS | 73.2 → 74.0 MiB | 77.2 → 74.9 MiB |
| CPU during hover cycles | 5.12% → 5.61% | 5.51% → 6.01% |
| Visual layer callback interval, median / p95 | 16.68 / 34.70 → 16.72 / 17.32 ms | 16.70 / 33.23 → 16.69 / 17.37 ms |

Five separately traced cycles per run measured roughly 120 ms from pointer entry to the first mask update and roughly 220 ms on leave, including the configured delays. All traces had zero visual-layer callbacks in the final two idle seconds and zero exclusive-zone updates during hover. Callback intervals describe compositor pacing, and the short run captures the effect of Stage 03's shorter default collapse as well as the new implementation.

## Stage 04 material and theme comparison

Isolated Hyprland checks covered light and dark palettes, selection and click-through, interrupted morphing, stable reservation and unchanged tiled window geometry. Glass blurred a patterned window under the expanded contour while preserving the exposed center. With the rule disabled, Glass rendered with translucency alone. Two virtual outputs picked up the same palette change without remapping their layers. A temporary theme fixture also covered missing and incomplete data, atomic file replacement, the installed Omarchy switcher's directory replacement sequence and an atomic theme symlink swap.

Stage 03 (`eddb723`) and Stage 04 ran in Release on a 1024×768 scale-1 60 Hz virtual output in a separate Hyprland 0.57.2 instance with AMD Renoir OpenGL. The comparison used two static tiled windows, the same palette, 30 seconds of idle sampling and 12 hover cycles on a 320×190 left section. The Glass rule enabled blur with size 6 and two passes for both revisions.

| Metric | Solid 03 → 04 | Glass 03 → 04 |
| --- | ---: | ---: |
| Idle Limbus CPU, one logical core | 0.00% → 0.00% | 0.00% → 0.00% |
| Idle Limbus PSS | 74.3 → 75.7 MiB | 76.7 → 76.5 MiB |
| Limbus CPU during hover cycles | 5.52% → 5.02% | 5.42% → 5.32% |
| Hyprland CPU during hover cycles | 2.76% → 2.27% | 2.66% → 2.66% |
| Visual layer callback interval, median / p95 | 16.67 / 17.23 → 16.69 / 17.43 ms | 16.67 / 16.88 → 16.69 / 17.66 ms |

Separate four-cycle traces showed zero visual-layer frame requests in the final two idle seconds. Callback intervals describe compositor pacing. The short run gives point estimates for this output and workload.

## Stage 05 focused comparison

Stage 04 (`2ea30f4`) and Stage 05 ran in Release and Solid on the same nested Hyprland 0.57.2 output (1276×872, scale 1, 60 Hz) with two tiled terminals. Each sample used two seconds of warm-up, eight seconds of idle measurement and six left-section hover cycles. CPU is expressed as a percentage of one logical CPU. PSS is the idle snapshot.

| Metric | Stage 04 | Stage 05 |
| --- | ---: | ---: |
| Idle CPU | 0.00% | 0.00% |
| Idle PSS | 74.91 MiB | 79.01 MiB |
| CPU during hover cycles | 4.17% | 4.35% |
| Left morph first visible change at 30 px (median of 3) | 184 ms | 183 ms |

With two windows, the first visible change in the workspace drawer's list region took a median of 163 ms after pointer entry, including the 100 ms hover delay. While the drawer was open, cropped captures changed a median of 22 ms after Hyprland's window-open event and 15 ms after close, with three samples each. The collapsed strip changed a median of 25.5 ms after six external workspace dispatch responses. Capture times include screencopy overhead. The comparison measures one output and a short workload.

## Stage 05.1 verification

Nested Hyprland confirmed one visual layer and four fixed reservations of 40/15/15/15 in left, top, right, bottom order. Tiled windows kept their geometry during the left morph in both materials. The workspace strip handled clicks and scrolling, and the drawer handled focus, move and close on disposable windows. Screenshots exercised the continuous frame, the left contour and clipping. The geometry test also covers small outputs and simultaneous sections.

In Stage 05 the documented bare replacement command left theme inheritance disabled. With inheritance enabled, Quickshell's file watch and asynchronous load responded to the installed switcher's directory replacement. The switcher writes the palette before attempting Omarchy Shell IPC. In Stage 05.1, the installed `omarchy-theme-set` updated both outputs of an independent Limbus instance and the default supervisor launch in a disposable home. The switcher ran in headless mode, and Omarchy Shell was absent from the nested session. The active desktop handoff and full retint workflow remain manual acceptance.

The Release comparison uses Stage 05 (`2915d01`), Hyprland 0.57.2 at 701×760, scale 1, 60 Hz and AMD Renoir OpenGL. Two tiled windows remained open. Each sample used two seconds of warm-up, eight seconds of idle sampling and six left-edge hover cycles. Stage 05 opened its left preview. Stage 05.1 opened the workspace drawer. Glass used translucency with compositor blur disabled.

| Metric | Solid 05 → 05.1 | Glass 05 → 05.1 |
| --- | ---: | ---: |
| Idle CPU, one logical CPU | 0.00% → 0.00% | 0.00% → 0.00% |
| Idle PSS | 88.9 → 78.7 MiB | 90.4 → 79.1 MiB |
| CPU during hover cycles | 5.10% → 7.29% | 5.28% → 7.28% |

These are short-run process measurements with different drawer contents. Frame timing and blur cost were outside this comparison.

## Stage 08 focused comparison

Release builds of Stage 05.1 (`768a681`) and Stage 08 ran on the same nested Hyprland 0.57.2 output (701×760, scale 1, 60 Hz) with two static tiled terminals and the same disposable MPRIS player. Both used Solid. The test excluded the host system bus and real audio hardware. Weather and tray were disabled. Each process warmed up for five seconds and was sampled idle for 60 seconds. Each interaction sample used six open/close cycles. The launcher sample also typed a search query each cycle.

| Metric | Stage 05.1 | Stage 08 |
| --- | ---: | ---: |
| Idle CPU, one logical CPU | 0.12% | 0.02% |
| Idle PSS | 82.33 MiB | 88.64 MiB |
| Workspace drawer cycles, CPU | 7.91% | 7.73% |
| Dashboard cycles, CPU | — | 10.49% |
| Media center cycles, CPU | — | 7.71% |
| Launcher and search cycles, CPU | — | 12.51% |
| PSS after interaction samples | 86.83 MiB | 101.48 MiB |

Workspace geometry and contents differ between revisions. The short interaction samples cover Limbus process CPU, and the post-interaction snapshots follow different workloads. Compositor and GPU cost, longer sessions, live weather, blur and multiple outputs remain outside this comparison.

## Stage 09 focused comparison

Release and Solid on the same nested Hyprland 0.57.2 output (701×760 at scale 1, 60 Hz), with two static terminals and a private PipeWire test sink. Weather and tray were disabled. Each shell warmed up for five seconds before the 60-second idle sample.

| Metric | Stage 08.1 (`0023144`) | Stage 09 |
| --- | ---: | ---: |
| Idle CPU, percent of one logical CPU | 0.000% | 0.017% |
| Quickshell PSS at end of idle | 84.89 MiB | 85.41 MiB |

The Stage 09 backlight monitor used an additional 1.11 MiB PSS. Two batches of 64 notification deliveries, history clearing and repeated volume updates ended at 88.48 and 87.80 MiB Quickshell PSS. The short run measures recovery after that workload.

## Stage 10 focused comparison

Release and Solid on nested Hyprland 0.57.2 at 704×760, scale 1, with two static terminals and a private notification bus. Weather and tray were disabled. This session had no PipeWire or system D-Bus. PSS includes Quickshell and the backlight helper. Each process warmed up for four seconds before a 25-second idle sample.

| Metric | Stage 09 (`69858b3`) | Stage 10 |
| --- | ---: | ---: |
| Idle CPU, percent of one logical CPU | 0.00% | 0.04% |
| Idle PSS | 84.90 MiB | 86.68 MiB |

An atomic JSON replacement changed the compositor reservations in about 141 ms, including the watcher delay and sampling. Settings open used 97.67 MiB. Visiting Appearance, Layout and Widgets and applying edits left 101.86 MiB at close, and 99.73 MiB after five more open/close cycles. These are short-run process snapshots. Long sessions, physical-device behavior and active-session replacement remain outside this measurement.

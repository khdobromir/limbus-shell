# Limbus roadmap

Implement one requested stage at a time. These are scope boundaries, not a request to implement everything. Each stage must have a working, verifiable result before advancing. Keep architecture notes concise and update them only when useful.

| Stage | Deliverable |
| --- | --- |
| 01 — Technical Foundation | Verify the installed stack; native QML module and local CMake/CTest presets; isolated standalone launch; minimal four-edge frame, fixed reservation, one hover drawer, click-through, basic Solid/Glass and adapter boundary. Investigate surface architecture and measure a baseline. |
| 02 — Edge Geometry | 15 px continuous frame, clamped logical geometry, a section on each edge, and a shared contour and input mask. Verified with two virtual outputs at mixed scale. |
| 03 — Morphing Engine | Reusable hover drawers, reversible transitions, stable input regions and interactions. |
| 04 — Material & Theme System | Shared Solid/Glass components, compositor blur where supported, live system theme inheritance and fallback. |
| 05 — Workspaces & Windows | Per-output workspace navigation, integrated window actions, and temporary Omarchy Shell replacement with recovery. |
| 05.1 — Primary Bar & Stabilization | Asymmetric 40/15/15/15 frame with a configurable primary width, vertical workspace and focused-window UI, replacement theme defaults, session-scoped handoff and confirmed Omarchy readiness. |
| 06 — System Dashboard | Clock/calendar, world clock, weather, system tray, keyboard layout, system indicators and useful device controls. |
| 07 — Media Center | MPRIS and media controls, with optional integration with the existing Spotify client. |
| 08 — Launcher & Search | Main menu and application, command and window navigation. Add search and clipboard features when required. |
| 08.1 — Stabilization & Visual Refinement | Keep launcher focus scoped to explicit use, support native tray menus, preserve the device action selected on press, and refine the vertical primary bar. |
| 09 — Notification Center & OSD | Shared native notifications, bounded history, Do Not Disturb, integrated banners and level OSD, with event-driven backlight updates. |
| 10 — Configuration | One reactive JSON configuration, integrated settings and recovery IPC, configurable indicators, and corrected notification lifetimes. |
| 11 — Platform Integration | Omarchy and Standalone installation, essential session services, verified compatibility, and optional distribution-specific actions and integrations. |
| 12 — Optimization & Release | Targeted profiling, stability, portability checks and release documentation. |

Stages 01–04 established the frame and material system. Stage 05 passed 16 of 17 user checks, including handoff and normal restoration. Live theme switching was the remaining check. Stage 05.1 fixes the replacement launch default and has a separate [manual acceptance](README.md#manual-acceptance) for the active desktop.

Stage 06 adds the left system dashboard, shared Quickshell device state, opt-in Open-Meteo weather and optional tray ownership. Wi-Fi authentication and Bluetooth pairing use available system tools. Internal brightness uses the Linux backlight class. The nested compositor verified fixed reservations, drawer behavior, tray registration and activation on a private D-Bus, and mute on a synthetic PipeWire sink. Active hardware and attended Omarchy handoff remain manual acceptance.

Stage 07 adds the bottom MPRIS center with a shared automatic or explicit player selection. A private D-Bus fixture verified player arrival and removal, external play/pause changes, commands and seeking. Spotify Connect remains optional follow-up work. The native Spotify player can appear through standard MPRIS.

Stage 08 adds application and window search, direct command mode, a compact main menu and focused-output launcher IPC. A nested two-output session verified keyboard and window focus, terminal desktop entries, output removal and click-through. Clipboard history remains out of scope.

Stage 08.1 uses Hyprland's focus grab for explicit launcher sessions and holds the current drawer while a native tray menu is visible. Device toggles preserve the target and operation selected on press. The primary bar uses monochrome line icons and dedicates more height to system indicators while limiting the workspace strip.

Stage 09 adds a shared Quickshell notification server with conflict-aware launch, a right-edge center, and output-local banners and level OSD. The backlight uses Linux kernel events and an asynchronous read of the actual level. See [notifications and levels](README.md#notifications-and-levels) for policies, limits and manual checks.

## Omarchy bar coverage

The installed reference for Stage 06 was Omarchy `4.6.0.r8798.gdbc2c90`, its shipped `config/omarchy/shell.json`, and the widget manifests under `shell/plugins`. The shipped bar places the menu and workspaces at the left, the clock and information around the center, and the tray and device controls at the right. The active-window widget is available in its manifest. Media is supplied through the audio panel and the MPRIS service. Limbus places compact indicators in the primary bar and uses the existing inward sections for details.

| Function | Stage | Interface |
| --- | --- | --- |
| Main menu | 08, 11 | GIO desktop activation, direct commands and standard session actions. Omarchy-specific menu commands and shortcuts belong in its adapter. |
| Workspaces and windows | 05, 05.1 | Quickshell Hyprland and Wayland toplevel models, with desktop entries for app icons. |
| Clock and calendar | 06 | Qt date, time and locale APIs. |
| World clock | 06 | Qt time-zone data and configurable cities. |
| Weather | 06, 11 | Open-Meteo forecast for explicitly configured coordinates. Omarchy's IP location endpoint and existing weather settings belong in its adapter if supported. |
| System indicators | 06, 09, 11 | Default microphone capture and device state are available. General screen recording and idle inhibition require a reliable state source. Notification state and level OSD use the shared services from Stage 09. Omarchy toggles, remote session and security-policy status require verified adapter sources in 11. |
| System tray | 06 | StatusNotifierItem and DBusMenu through Quickshell. |
| Keyboard layout | 06 | Hyprland keyboard-layout events and compositor actions. |
| AI agents | 11 | Omarchy agent/provider data and usage mechanisms are adapter integration. There is no common Linux API for their usage and balances. |
| Bluetooth | 06 | Quickshell Bluetooth over BlueZ. |
| Networking | 06 | Quickshell Networking over NetworkManager. |
| Audio | 06, 11 | Quickshell PipeWire for volume, devices and mixer state. Optional Shure MV7+ DSP and hardware-specific controls in 11. |
| Display and brightness | 06, 11 | Hyprland for outputs and Linux backlight interfaces for brightness. Omarchy monitor presets and optional camera tuning are platform integration. |
| Battery and power | 06, 11 | UPower, power-profiles-daemon and logind. Platform-specific charge limits and power actions go in the adapter. |
| System updates | 11 | Distribution-specific read-only availability and an explicit update action. Omarchy's flow uses `omarchy-update-available` and `omarchy-update`. |
| Media controls | 07 | Quickshell MPRIS for current track and playback controls. Existing Spotify support is optional. |

Review the upstream license and notices before adopting any implementation. Stage 05.1 uses Omarchy's behavior and Caelestia's interaction and geometry as references. [Omarchy repository and license](https://github.com/omacom/omarchy) · [Caelestia Shell license](https://github.com/caelestia-dots/shell/blob/main/LICENSE)

Persistent replacement requires a verified Wayland session lock, authentication and unlock, idle/suspend locking, and a working polkit agent. Establish ownership of login/logout/power actions, wallpaper, global shortcuts, notifications and OSD before offering an unattended replacement.

# Limbus roadmap

Implement one requested stage at a time. These are scope boundaries, not a request to implement everything. Each stage must have a working, verifiable result before advancing. Keep architecture notes concise and update them only when useful.

| Stage | Deliverable |
| --- | --- |
| 01 — Technical Foundation | Verify the installed stack; native QML module and local CMake/CTest presets; isolated standalone launch; minimal four-edge frame, fixed reservation, one hover drawer, click-through, basic Solid/Glass and adapter boundary. Investigate surface architecture and measure a baseline. |
| 02 — Edge Geometry | 15 px continuous frame, clamped logical geometry, a section on each edge, and a shared contour and input mask. Verified with two virtual outputs at mixed scale. |
| 03 — Morphing Engine | Reusable hover drawers, reversible transitions, stable input regions and interactions. |
| 04 — Material & Theme System | Shared Solid/Glass components, compositor blur where supported, live system theme inheritance and fallback. |
| 05 — Workspaces & Windows | Workspace and window navigation and management. |
| 06 — System Dashboard | Clock/calendar and useful system controls; minimal monitoring. |
| 07 — Media Center | MPRIS and media controls; optional integration with the existing Spotify client. |
| 08 — Launcher & Search | Application, command and window navigation; additional search/clipboard features when required. |
| 09 — Notification Center | Notifications, history and relevant OSD; avoid competing notification daemons. |
| 10 — Configuration | User settings and customization; graphical settings if still needed. |
| 11 — Platform Integration | Omarchy and Standalone installation/integration; reversible replacement and verified compatibility. |
| 12 — Optimization & Release | Targeted profiling, stability, portability checks and release documentation. |

Stages 01–03 are complete. Stage 03 passed local checks and isolated Hyprland acceptance for reversible morphing, section switching, hit regions, fixed reservation, and both materials. See [manual acceptance](README.md#manual-acceptance) to reproduce the checks and the [architecture note](ARCHITECTURE.md#stage-03-focused-comparison) for the comparison with Stage 02.

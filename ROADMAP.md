# Limbus roadmap

Implement one requested stage at a time. These are scope boundaries, not a request to implement everything. Each stage must have a working, verifiable result before advancing. Keep architecture notes concise and update them only when useful.

| Stage | Deliverable |
| --- | --- |
| 01 — Technical Foundation | Verify the installed stack; native QML module and local CMake/CTest presets; isolated standalone launch; minimal four-edge frame, fixed reservation, one hover drawer, click-through, basic Solid/Glass and adapter boundary. Investigate surface architecture and measure a baseline. |
| 02 — Edge Geometry | Continuous organic contours and clean corners; sizing, logical scale and multi-output geometry. |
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

Stage 01 is complete. The prototype passed local checks and representative Hyprland acceptance in an isolated session. See the [architecture note](ARCHITECTURE.md) for the measured baseline and remaining platform limits.

---
name: wayland-quickshell
description: Implement or debug Limbus layer-shell surfaces, fixed exclusive zones, input masks, monitor scaling, fullscreen behavior, compositor blur, Hyprland integration, and Omarchy/Standalone adapters.
---

# Wayland / Quickshell

## Workflow

1. Identify the installed Quickshell and Hyprland versions, active session, outputs, scale and existing shell surfaces. Inspect version-matched docs/type metadata. Do not assume a plugin API exists.
2. Treat three quantities independently: rendered contour, pointer input region, and reserved workspace. Transparent pixels do not automatically pass through pointer input. Use supported input masks; if approximation is necessary, document and test it.
3. Keep the reservation fixed to the collapsed frame. Layer-shell exclusive zones have anchor/protocol constraints: do not assume a single full-screen surface can reserve all four edges. Choose the simplest verified arrangement of visual and reservation surfaces. Avoid gaps, overlapping glass alpha at corners and unnecessary full-screen buffers.
4. Drawers must expand over windows without changing their tiling geometry. Keep input active only where needed, use appropriate keyboard interactivity, and test fast cursor movement/reversal. Handle fullscreen intentionally; avoid obstructing fullscreen apps unless explicitly required.
5. Use Quickshell's existing compositor/system interfaces; prefer event subscriptions over shell polling. Keep Hyprland-specific code out of generic UI/geometry and Omarchy-specific code inside its adapter.
6. For Glass, use supported compositor layer rules with a stable, unique namespace when available. Verify blur is limited as intended; do not edit user configuration automatically. Provide optional reversible instructions when rules are required. Solid must remain usable with blur unavailable.
7. Run an isolated development instance with a verified launch/stop method. Never stop unrelated Quickshell or Omarchy services. If existing panels conflict with reservation, explain a safe manual test procedure rather than modifying them.
8. Verify representative tiled windows before/during/after expansion, click-through, focus, rapid hover, corners, fullscreen and shutdown. Test scaling, output changes and multiple monitors when available. Report unsupported or untested cases distinctly.

## References

- https://quickshell.org/docs/ (installed release)
- https://wiki.hypr.land/ (installed release)
- https://wayland.app/protocols/wlr-layer-shell-unstable-v1
- https://github.com/omacom/omarchy (match installed revision for integration)

Do not claim portable or in-process Omarchy support based only on a standalone launch.

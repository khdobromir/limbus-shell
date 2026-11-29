# Limbus

A theme-independent, adaptive desktop shell for Hyprland. Its continuous four-sided edge frame expands organically on hover, without a dock or rearranging application windows.

**Status:** pre-implementation. This repository currently contains development instructions and a roadmap, not a runnable shell.

## Direction

C++26 (supported features), Qt 6 / QML, Qt Quick, Quickshell, CMake and Ninja. Independent core with Omarchy and Standalone adapters. Solid and translucent Liquid Glass materials share the same components; system theme inheritance has a configurable fallback.

Target platforms: Omarchy, CachyOS and Arch Linux with Hyprland. Compatibility is a goal, not yet tested.

## Development

Start Codex from the repository root. `AGENTS.md` defines permanent rules; `.agents/skills/` contains eight task-specific skills. `ROADMAP.md` defines stage boundaries. Stage 01 will establish actual dependencies, CMake presets, local CTest checks, build/run/stop instructions and an architecture note.

There is no hosted CI/CD. No implementation or dependencies have been installed by this starter package.

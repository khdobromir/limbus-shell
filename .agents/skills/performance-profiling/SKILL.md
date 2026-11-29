---
name: performance-profiling
description: Measure and investigate Limbus CPU, memory, rendering, animation smoothness, GPU/compositor overhead, startup or idle behavior after rendering/animation/architecture changes or reported performance problems. Not needed for ordinary small edits.
---

# Performance profiling

## Procedure

1. State the question and baseline: exact revision, build type, Qt/Quickshell/Hyprland versions, output resolution/scale/refresh, material, other active panels, and power conditions where relevant. Prefer Release, same hardware and workload.
2. Identify the exact Limbus process and any helpers. Do not sample or stop unrelated Quickshell instances. Compare with the previous implementation or a comparable standard shell only if the conditions can be matched.
3. Measure static idle after warm-up (normally at least 60 seconds) and repeat a representative animation workload. For rendering/material changes, test Solid and Glass separately; record whether compositor blur is actually active. Use the same cycle count, timing and geometry for comparisons.
4. Use available tools, without installing packages or escalating privileges automatically:
   - `/proc/<pid>/smaps_rollup` for PSS/RSS (include helpers where relevant; note access restrictions).
   - `pidstat` or process CPU-time deltas for average CPU as a percentage of one logical CPU; report sampling interval and peaks when available.
   - Qt Quick profiler/scene graph diagnostics for render timing; measure delivered frames/presentation separately if supported. Do not equate render duration with presentation or claim FPS from a proxy without labeling it.
   - `perf`, `amdgpu_top` or existing compositor diagnostics when available; distinguish whole-GPU/Hyprland counters from app-specific attribution.
   - Startup timing to an observable ready/visible event, not merely process creation. Record warm/cold conditions.
5. Locate the cause before optimizing: idle wakeups, repeated polling, binding churn, excessive surface dimensions, texture/offscreen allocations, overdraw, blur or shader cost. Prefer fewer updates and smaller surfaces before introducing native complexity.
6. Change one meaningful factor at a time, then repeat the same measurement. Preserve visual correctness, input handling and fixed reservation. Record noise, unavailable tools and tradeoffs; never invent numbers.

## Output

Provide a compact before/after table with units and conditions, the cause or remaining uncertainty, and the smallest justified change. If no suitable compositor or hardware is available, provide a reproducible procedure and mark measurements unexecuted. Targets in stage prompts are engineering goals, not grounds for hiding results.

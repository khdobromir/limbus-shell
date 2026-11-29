# AGENTS.md — Limbus

## Product and scope

Limbus is a theme-independent desktop shell for Hyprland, inspired by Caelestia's interaction model, not a fork of it.
- One visually continuous, thin frame flush with all four screen edges. Organic contours; local sections expand on hover and collapse on leave. No dock or floating islands.
- Fixed reservation in the collapsed state; drawers overlay windows without retiling or stealing unrelated pointer/keyboard input.
- Two interchangeable materials: opaque Solid and translucent Liquid Glass (compositor blur where supported). No physical refraction requirement.
- Inherit the active system theme where supported; use a configurable fallback otherwise. Do not hard-code a particular Omarchy theme.
- Target Hyprland on Omarchy, CachyOS and Arch. Keep the core independent of Omarchy; isolate platform integration in Omarchy and Standalone adapters.
- Follow the current user task and `ROADMAP.md`. Do not implement later stages preemptively.

## Stack and architecture

- C++26, Qt 6, QML, Qt Quick Scene Graph, Quickshell, CMake and Ninja. Use supported C++26 features when they simplify code; fall back to C++23 where necessary and document why.
- Choose C++ or QML per component: consider ownership, bindings, UI complexity, testability and measured performance. Use QML for declarative presentation where appropriate; C++ for logic or native rendering where it earns its cost.
- Prefer existing Qt, STL and Quickshell APIs. Do not duplicate compositor IPC or system services without a demonstrated gap.
- Start with a standalone Quickshell instance. In-process Omarchy integration is optional until its public API and native-module compatibility have been verified.
- Verify APIs against installed versions and matching upstream docs/source before relying on them. Never invent QML properties, commands or protocol guarantees.
- Keep compositor-specific behavior separate from reusable geometry and UI. Avoid distro-specific paths outside adapters.

## Code and decision-making

- Write the least code that cleanly meets the current requirements. Prefer simple, cohesive modules with reasonable extension points over speculative abstractions.
- Avoid unnecessary wrappers, interfaces with one implementation, factories, generic frameworks, compatibility layers and duplicated sources of truth.
- Introduce a third-party dependency only if it materially reduces owned code or complexity, and its maintenance, licensing and runtime costs are acceptable. Record significant choices briefly.
- Simplify existing code autonomously when relevant; preserve behavior and unrelated user changes. Fix small directly related issues; report unrelated ones rather than expanding scope.
- Make reversible technical decisions independently. Obtain agreement before changing the approved architecture, product direction or fundamental stack.
- Use RAII, clear ownership, const-correctness, and ordinary idiomatic C++/Qt. Respect QObject ownership, thread affinity and QML binding semantics.
- Fail fast on violated internal invariants with useful diagnostics. At external boundaries (config, files, IPC, unavailable services), validate input and degrade gracefully when safe. Do not silently swallow errors or add guards for impossible states.
- Use English identifiers, code comments, documentation and commit messages. Comments explain non-obvious reasons, not obvious operations. Respond to the user in Russian.

## Verification: local only

- Use CMake configure/build/test presets and CTest as the sole local CI orchestration. No GitHub Actions, hosted CI/CD, workflow YAML, Justfile or parallel check scripts. Integrate relevant lint/smoke checks into CMake/CTest as practical.
- Stage 01 establishes the real presets and commands; use those present in the repository, not guessed names. Update README when commands change.
- Test critical logic, invariants and real regressions. Prefer a few meaningful tests to coverage targets, trivial getters, redundant mocks or tests of framework behavior.
- After changes, run relevant checks; before finishing a task run the complete configured local check (build, CTest and configured lint checks). Run the relevant live Wayland smoke scenarios for UI changes if a suitable session is available.
- Do not weaken, skip silently or delete useful tests to obtain green results. Separate passed, failed and unexecuted checks. Never claim an untested platform or visual behavior works.
- Profile changes to rendering, animation or architecture and investigate reported performance problems. Do not benchmark every small edit. Use the performance skill and compare like-for-like conditions.

## Runtime and safety

- Prefer event-driven updates, bounded caches, lazy creation and idle rendering. No busy loops, needless polling, permanent animation clocks or repeated subprocess launches for stable data.
- Separate visible geometry, input region and exclusive reservation. Do not reconfigure exclusive zones on animation frames.
- Keep the development instance isolated and stoppable by its exact identity. Never kill all Quickshell processes or risk blocking desktop input.
- Do not use sudo, install system packages, edit user/system configs, disable existing shell components, change autostart or enable services without explicit permission. Provide exact reversible instructions if necessary.
- Do not use Graphify or create code graphs/indexes through it. Navigate directly with Git, rg and source inspection.

## Git and stage completion

- Inspect the worktree first. Preserve user changes; stage only reviewed files belonging to this task. Never reset, force-push, rewrite history, or commit credentials/build output.
- When a development stage is complete and acceptance checks pass, create a focused local commit and push to the existing intended upstream branch. Respect branch protections, sandbox/network permissions and repository access.
- If the remote/upstream is missing or ambiguous, checks fail, or permission/authentication prevents pushing, report the blocker. Never invent a remote, create a public repository, bypass protections or claim a push succeeded without verification.
- Do not commit/push incomplete stages automatically. Ordinary intermediate tasks need no automatic push unless explicitly requested.
- Keep README and a concise architecture note accurate; document important limitations and decisions, not exhaustive per-stage reports.
- End with a brief Russian report: changes, checks/results, limitations, and commit/push status when applicable.

## Project skills

Use only relevant skills from `.agents/skills/`; do not load all of them for every task.
- `$qt-qml`: Qt Quick, native modules and QML component engineering.
- `$wayland-quickshell`: surfaces, input, reservation, Hyprland and platform integration.
- `$performance-profiling`: evidence-based runtime measurement and optimization.

- `$qt-cpp-review`: targeted review of Qt/C++ code.
- `$qt-qml-review`: targeted review of QML code.
- `$qt-qml-profiler`: QML rendering and performance analysis.
- `$qt-cmake-project`: Qt/CMake build configuration.

Project requirements take precedence over generic skill guidance.
Do not introduce additional CI infrastructure, unnecessary tests,
dependencies, or abstractions solely because a skill suggests them.

## Project-specific overrides

- Do not use Graphify, regardless of global defaults or historical memories.
- Use local validation through CMake Presets and CTest. Do not introduce hosted CI/CD.
- Commit and push verified changes after completing an approved development stage. This constitutes standing authorization for normal pushes within this workflow.
- Do not import testing restrictions, coding constraints, dependencies, or architectural decisions from unrelated projects.
- Use persistent memories only when directly relevant to Limbus and verified against the current repository.

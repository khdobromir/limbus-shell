#!/usr/bin/env bash
set -eu

fixture=$(mktemp -d)
trap 'if [[ -n ${shell_pid:-} ]]; then kill "$shell_pid" 2>/dev/null || true; wait "$shell_pid" || true; fi; rm -rf "$fixture"' EXIT
export HOME=$fixture
export XDG_RUNTIME_DIR="$fixture/run"
export XDG_CONFIG_HOME="$fixture/settings"
export QML_IMPORT_PATH="$3"
export QT_QPA_PLATFORM=offscreen
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS
export QS_DISABLE_CRASH_HANDLER=1
export LIMBUS_BACKGROUND='#777777'
unset LIMBUS_FOREGROUND
current="$HOME/.local/state/omarchy/current"
mkdir -m 700 "$XDG_RUNTIME_DIR"
mkdir -p "$current"
mkdir -p "$fixture/config/adapters"
cp "$2/tests/theme_fixture.qml" "$fixture/config/shell.qml"
cp "$2/qml/VisualStyle.qml" "$fixture/config/"
cp "$2/qml/adapters/OmarchyPalette.qml" "$fixture/config/adapters/"
"$1" -n -p "$fixture/config/shell.qml" >"$fixture/log" 2>&1 &
shell_pid=$!

expect() {
    local actual attempt
    for ((attempt=0; attempt<60; attempt++)); do
        actual=$(sed -n 's/^.*PALETTE //p' "$fixture/log" | tail -n 1)
        [[ $actual == "$1" ]] && return
        sleep 0.05
    done
    cat "$fixture/log" >&2
    printf 'Expected %s, got %s\n' "$1" "$actual" >&2
    return 1
}

palette() {
    printf 'background = "%s"\nforeground = "%s"\n' "$2" "$3" >"$1"
}

expect '#777777 #000000'
mkdir "$current/theme"
palette "$current/theme/colors.toml" '#efe5da' '#282522'
expect '#efe5da #282522'
printf 'background = "#ffffff"\n' >"$current/theme/colors.toml"
sleep 0.2
expect '#efe5da #282522'
rm "$current/theme/colors.toml"
sleep 0.2
expect '#efe5da #282522'
palette "$current/new" '#123456' '#fedcba'
mv -f "$current/new" "$current/theme/colors.toml"
expect '#123456 #fedcba'
mv "$current/theme" "$fixture/old"
mkdir "$fixture/first" "$fixture/second"
palette "$fixture/first/colors.toml" '#191919' '#ededed'
palette "$fixture/second/colors.toml" '#eeeeee' '#111111'
ln -s "$fixture/first" "$current/theme"
expect '#191919 #ededed'
ln -s "$fixture/second" "$current/new"
mv -Tf "$current/new" "$current/theme"
expect '#eeeeee #111111'
palette "$fixture/first/colors.toml" '#414141' '#f0f0f0'
sleep 0.2
expect '#eeeeee #111111'
palette "$current/theme/colors.toml" '#313131' '#fafafa'
expect '#313131 #fafafa'

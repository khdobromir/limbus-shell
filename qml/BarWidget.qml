pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import "adapters"

Loader {
    id: widget

    required property string kind
    required property VisualStyle visualStyle
    required property SystemState system
    required property MediaState media
    required property HyprlandState desktop
    required property NotificationState notices
    property bool compact: true

    signal selected(string page)
    signal trayMenuChanged(icon: Item, visible: bool)

    sourceComponent: kind === "tray-item" ? trayItem : indicator

    Component {
        id: trayItem

        TrayIcon {
            id: trayIcon

            visualStyle: widget.visualStyle
            focusPolicy: widget.compact ? Qt.NoFocus : Qt.StrongFocus
            trayItem: widget.system.trayItems[0] ?? null
            onMenuVisibilityChanged: shown => widget.trayMenuChanged(trayIcon, shown)
        }
    }

    Component {
        id: indicator

        FrameButton {
            id: button

            readonly property string kind: widget.kind
            readonly property SystemState system: widget.system
            readonly property bool available: kind === "notifications" && (widget.notices?.available ?? false)
            readonly property bool dnd: available && widget.notices.dnd
            readonly property int unread: available ? widget.notices.unreadCount : 0
            readonly property bool muted: kind === "audio" && (system.sink?.audio?.muted ?? false)
            readonly property bool charging: kind === "battery" && system.battery?.state === UPowerDeviceState.Charging
            readonly property string time: kind === "clock" ? Qt.formatTime(system.clock.date, system.timeFormat) : ""
            readonly property var forecast: kind === "weather" ? system.weather.forecast : null
            readonly property var keyboard: kind === "keyboard" ? widget.desktop.mainKeyboard : null

            visualStyle: widget.visualStyle
            compact: widget.compact
            focusPolicy: compact ? Qt.NoFocus : Qt.StrongFocus
            glyphWithText: kind === "battery"
            font: compact ? Qt.font({family: visualStyle.textFont.family, pixelSize: 11}) : visualStyle.textFont
            glyph: {
                if (!compact)
                    return "";
                switch (kind) {
                case "clock": return "";
                case "weather": return forecast?.temperature === undefined ? "weather" : "";
                case "media": return widget.media.player?.isPlaying ? "play" : "media";
                case "tray": return "tray";
                case "keyboard": return text === "" ? "keyboard" : "";
                case "notifications": return !available || dnd ? "bell-off" : "bell";
                case "network": return system.activeNetworks.length === 0 ? "network-off"
                    : system.activeNetworks.some(network => network.device?.type === DeviceType.Wired) ? "wired" : "network";
                case "bluetooth": return "bluetooth";
                case "audio": return system.microphoneActive ? "mic" : muted ? "mute" : "volume";
                case "brightness": return "brightness";
                case "battery": return charging ? "charging" : "battery";
                case "power": return "power";
                default: return "";
                }
            }

            text: {
                if (!compact)
                    return description;
                switch (kind) {
                case "clock": return time.replace(":", "\n");
                case "weather": return forecast?.temperature === undefined ? "" : qsTr("%1°").arg(Math.round(forecast.temperature));
                case "keyboard": return keyboard?.layout.split(",")[keyboard.active_layout_index] ?? "";
                case "battery": return qsTr("%1%").arg(Math.round((system.battery?.percentage ?? 0) * 100));
                default: return "";
                }
            }

            description: {
                switch (kind) {
                case "clock": return qsTr("Calendar · %1").arg(time);
                case "weather": return forecast?.code === undefined ? qsTr("Weather")
                    : qsTr("Weather · %1").arg(system.weatherCondition(forecast.code));
                case "media": return widget.media.player?.trackTitle || qsTr("Media center");
                case "tray": return qsTr("System tray · %1 items").arg(system.trayItems.length);
                case "keyboard": return keyboard?.active_keymap ?? qsTr("Keyboard layouts");
                case "notifications": return !available ? qsTr("Notifications unavailable") : dnd
                    ? qsTr("Do Not Disturb · %n unread", "", unread) : qsTr("Notifications · %n unread", "", unread);
                case "network": return system.activeNetworks.map(network => network.name).join(", ") || qsTr("Networking");
                case "bluetooth": return qsTr("Bluetooth");
                case "audio": return system.microphoneActive ? qsTr("Audio · microphone in use")
                    : muted ? qsTr("Output muted") : system.sink?.ready
                        ? qsTr("Output · %1%").arg(Math.round(system.sink.audio.volume * 100)) : qsTr("Audio");
                case "brightness": return qsTr("Display and brightness");
                case "battery": return system.battery
                    ? qsTr("Battery · %1%").arg(Math.round(system.battery.percentage * 100)) : qsTr("Battery unavailable");
                case "power": return qsTr("Power");
                default: return "";
                }
            }

            ink: {
                switch (kind) {
                case "media": return widget.media.player?.isPlaying ? visualStyle.accent : visualStyle.foreground;
                case "tray": return system.trayItems.some(item => item.status === Status.NeedsAttention)
                    ? visualStyle.urgent : visualStyle.foreground;
                case "notifications": return !available ? visualStyle.muted
                    : dnd || unread > 0 ? visualStyle.accent : visualStyle.foreground;
                case "network": return system.activeNetworks.length === 0 ? visualStyle.muted : visualStyle.foreground;
                case "bluetooth": return system.bluetooth?.enabled ? visualStyle.accent : visualStyle.muted;
                case "audio": return system.microphoneActive ? visualStyle.accent
                    : system.sink?.ready ? visualStyle.foreground : visualStyle.muted;
                case "battery": return system.lowBattery ? visualStyle.urgent
                    : charging ? visualStyle.accent : visualStyle.foreground;
                default: return visualStyle.foreground;
                }
            }

            onClicked: widget.selected(kind)
            WheelHandler {
                enabled: button.kind === "audio"
                target: null
                onWheel: event => {
                    const sink = button.system.sink;
                    const delta = event.angleDelta.y;
                    if (sink?.ready && sink.audio && delta)
                        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + Math.sign(delta) * 0.04));
                }
            }
        }
    }
}

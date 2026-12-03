pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import "adapters"

Flickable {
    id: strip

    required property VisualStyle visualStyle
    required property SystemState system
    required property MediaState media
    required property HyprlandState desktop
    required property NotificationState notices

    signal selected(string page)
    signal mediaRequested()
    signal notificationsRequested()
    signal trayMenuChanged(icon: Item, visible: bool)

    readonly property string time: Qt.formatTime(system.clock.date, system.timeFormat)
    readonly property int slots: 11 + Number(system.hasBattery) + Number(hasTrayIcon)
    readonly property int slot: Math.max(25, Math.min(31, Math.floor((height - 16) / slots)))
    readonly property bool hasTrayIcon: height >= 335 && system.trayItems.length > 0

    contentWidth: width
    contentHeight: buttons.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    interactive: contentHeight > height

    Basic.ScrollBar.vertical: Basic.ScrollBar {
        policy: strip.interactive ? Basic.ScrollBar.AsNeeded : Basic.ScrollBar.AlwaysOff
        width: 3
    }

    component StripButton: FrameButton {
        width: strip.width
        height: strip.slot
        visualStyle: strip.visualStyle
        compact: true
        font.pixelSize: 11
    }

    Column {
        id: buttons

        width: strip.width

        StripButton {
            text: strip.time.replace(":", "\n")
            height: strip.slot + 6
            description: qsTr("Calendar · %1").arg(strip.time)
            onClicked: strip.selected("calendar")
        }

        StripButton {
            readonly property var forecast: strip.system.weather.forecast
            glyph: forecast.temperature === undefined ? "weather" : ""
            text: forecast.temperature === undefined ? "" : qsTr("%1°").arg(Math.round(forecast.temperature))
            description: forecast.code === undefined ? qsTr("Weather")
                : qsTr("Weather · %1").arg(strip.system.weatherCondition(forecast.code))
            onClicked: strip.selected("weather")
        }

        StripButton {
            glyph: strip.media.player?.isPlaying ? "play" : "media"
            ink: strip.media.player?.isPlaying ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: strip.media.player?.trackTitle || qsTr("Media center")
            onClicked: strip.mediaRequested()
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(18, strip.width)
            height: 1
            color: strip.visualStyle.border
        }

        Item {
            width: 1
            height: Math.max(5, strip.height - strip.slots * strip.slot - 7 - (strip.system.hasBattery ? 4 : 0))
        }

        Repeater {
            model: strip.hasTrayIcon ? strip.system.trayItems.slice(0, 1) : []
            TrayIcon {
                id: trayIcon
                required property SystemTrayItem modelData
                width: strip.width
                height: strip.slot
                visualStyle: strip.visualStyle
                trayItem: modelData
                onMenuVisibilityChanged: visible => strip.trayMenuChanged(trayIcon, visible)
            }
        }

        StripButton {
            glyph: "tray"
            description: qsTr("System tray · %1 items").arg(strip.system.trayItems.length)
            ink: strip.system.trayItems.some(item => item.status === Status.NeedsAttention)
                ? strip.visualStyle.urgent : strip.visualStyle.foreground
            onClicked: strip.selected("tray")
        }

        StripButton {
            readonly property var keyboard: strip.desktop.mainKeyboard
            text: keyboard?.layout.split(",")[keyboard.active_layout_index] ?? ""
            glyph: text === "" ? "keyboard" : ""
            description: keyboard?.active_keymap ?? qsTr("Keyboard layouts")
            onClicked: strip.selected("keyboard")
        }

        StripButton {
            readonly property bool available: strip.notices?.available ?? false
            readonly property int unread: strip.notices?.unreadCount ?? 0
            glyph: !available || strip.notices?.dnd ? "bell-off" : "bell"
            ink: !available ? strip.visualStyle.muted
                : strip.notices?.dnd || unread > 0 ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: !available ? qsTr("Notifications unavailable") : strip.notices?.dnd
                ? qsTr("Do Not Disturb · %n unread", "", unread) : qsTr("Notifications · %n unread", "", unread)
            onClicked: strip.notificationsRequested()
        }

        StripButton {
            glyph: strip.system.activeNetworks.length === 0 ? "network-off"
                : strip.system.activeNetworks.some(network => network.device?.type === DeviceType.Wired)
                    ? "wired" : "network"
            ink: strip.system.activeNetworks.length === 0 ? strip.visualStyle.muted : strip.visualStyle.foreground
            description: strip.system.activeNetworks.map(network => network.name).join(", ") || qsTr("Networking")
            onClicked: strip.selected("network")
        }

        StripButton {
            glyph: "bluetooth"
            ink: strip.system.bluetooth?.enabled ? strip.visualStyle.accent : strip.visualStyle.muted
            description: qsTr("Bluetooth")
            onClicked: strip.selected("bluetooth")
        }

        StripButton {
            readonly property bool muted: strip.system.sink?.audio?.muted ?? false
            glyph: strip.system.microphoneActive ? "mic" : muted ? "mute" : "volume"
            ink: strip.system.microphoneActive ? strip.visualStyle.accent
                : strip.system.sink?.ready ? strip.visualStyle.foreground : strip.visualStyle.muted
            description: strip.system.microphoneActive ? qsTr("Audio · microphone in use")
                : muted ? qsTr("Output muted") : strip.system.sink?.ready
                    ? qsTr("Output · %1%").arg(Math.round(strip.system.sink.audio.volume * 100)) : qsTr("Audio")
            onClicked: strip.selected("audio")
            WheelHandler {
                target: null
                onWheel: event => {
                    const sink = strip.system.sink;
                    const delta = event.angleDelta.y;
                    if (sink?.ready && sink.audio && delta)
                        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + Math.sign(delta) * 0.04));
                }
            }
        }

        StripButton {
            glyph: "brightness"
            description: qsTr("Display and brightness")
            onClicked: strip.selected("display")
        }

        StripButton {
            visible: strip.system.hasBattery
            height: strip.slot + 4
            padding: 0
            readonly property bool charging: strip.system.battery?.state === UPowerDeviceState.Charging
            glyph: charging ? "charging" : "battery"
            glyphWithText: true
            text: visible ? qsTr("%1%").arg(Math.round(strip.system.battery.percentage * 100)) : ""
            ink: strip.system.lowBattery ? strip.visualStyle.urgent : charging
                ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: qsTr("Battery · %1").arg(text)
            onClicked: strip.selected("power")
        }

        StripButton {
            glyph: "power"
            description: qsTr("Power")
            onClicked: strip.selected("power")
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import "adapters"

Flickable {
    id: strip

    required property VisualStyle visualStyle
    required property SystemState system
    required property MediaState media
    required property HyprlandState desktop

    signal selected(string page)
    signal mediaRequested()

    readonly property string time: Qt.formatTime(system.clock.date, system.timeFormat)
    readonly property int slot: Math.max(24, Math.min(34, Math.floor((height - 9) / (hasTrayIcon ? 11 : 10))))
    readonly property bool hasTrayIcon: height >= 273 && system.trayItems.length > 0
    readonly property int extraTrayItems: system.trayItems.length - (hasTrayIcon ? 1 : 0)

    contentWidth: width
    contentHeight: buttons.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    interactive: contentHeight > height

    Basic.ScrollBar.vertical: Basic.ScrollBar {
        policy: strip.interactive ? Basic.ScrollBar.AsNeeded : Basic.ScrollBar.AlwaysOff
        width: 4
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
            height: strip.slot + 9
            description: qsTr("Calendar · %1").arg(strip.time)
            onClicked: strip.selected("calendar")
        }

        StripButton {
            readonly property var forecast: strip.system.weather.forecast
            text: forecast.temperature === undefined ? "☁" : qsTr("%1°").arg(Math.round(forecast.temperature))
            description: forecast.code === undefined ? qsTr("Weather")
                : qsTr("Weather · %1").arg(strip.system.weatherCondition(forecast.code))
            onClicked: strip.selected("weather")
        }

        StripButton {
            text: strip.media.player?.isPlaying ? "▶" : "♫"
            ink: strip.media.player?.isPlaying ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: strip.media.player?.trackTitle || qsTr("Media center")
            onClicked: strip.mediaRequested()
        }

        Repeater {
            model: strip.hasTrayIcon ? strip.system.trayItems.slice(0, 1) : []
            TrayIcon {
                required property SystemTrayItem modelData
                width: strip.width
                height: strip.slot
                visualStyle: strip.visualStyle
                trayItem: modelData
            }
        }

        StripButton {
            text: strip.extraTrayItems > 0 ? "+" + strip.extraTrayItems : "⋯"
            description: qsTr("System tray · %1 items").arg(strip.system.trayItems.length)
            ink: strip.system.trayItems.some(item => item.status === Status.NeedsAttention)
                ? strip.visualStyle.urgent : strip.visualStyle.foreground
            onClicked: strip.selected("tray")
        }

        StripButton {
            readonly property var keyboard: strip.desktop.mainKeyboard
            text: keyboard?.layout.split(",")[keyboard.active_layout_index] ?? "KB"
            description: keyboard?.active_keymap ?? qsTr("Keyboard layouts")
            onClicked: strip.selected("keyboard")
        }

        StripButton {
            text: strip.system.activeNetworks.length === 0 ? "×" : "↕"
            description: strip.system.activeNetworks.map(network => network.name).join(", ") || qsTr("Networking")
            onClicked: strip.selected("network")
        }

        StripButton {
            text: "BT"
            ink: strip.system.bluetooth?.enabled ? strip.visualStyle.accent : strip.visualStyle.muted
            description: qsTr("Bluetooth")
            onClicked: strip.selected("bluetooth")
        }

        StripButton {
            readonly property bool muted: strip.system.sink?.audio?.muted ?? false
            text: muted ? "×" : strip.system.sink?.ready
                ? qsTr("%1%").arg(Math.round(strip.system.sink.audio.volume * 100)) : "♪"
            ink: strip.system.microphoneActive ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: strip.system.microphoneActive ? qsTr("Audio · microphone in use")
                : strip.system.source?.audio?.muted ? qsTr("Audio · microphone muted") : qsTr("Audio")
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
            text: "☀"
            description: qsTr("Display and brightness")
            onClicked: strip.selected("display")
        }

        StripButton {
            text: strip.system.hasBattery ? qsTr("%1%").arg(Math.round(strip.system.battery.percentage * 100)) : "⏻"
            ink: strip.system.lowBattery ? strip.visualStyle.urgent : strip.system.battery?.state === UPowerDeviceState.Charging
                ? strip.visualStyle.accent : strip.visualStyle.foreground
            description: qsTr("Battery and power")
            onClicked: strip.selected("power")
        }
    }
}

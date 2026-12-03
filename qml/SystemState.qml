pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Limbus.Core

Item {
    id: systemState

    required property Configuration settings
    readonly property var clockSettings: settings.effective.clock
    readonly property var weatherSettings: settings.effective.weather
    readonly property alias tools: platform
    readonly property alias clock: clock
    readonly property alias weather: forecastClient
    readonly property string timeFormat: {
        const mode = clockSettings.format;
        if (mode === "12")
            return "h:mm AP";
        if (mode === "24")
            return "HH:mm";
        const locale = Qt.locale().timeFormat(Locale.ShortFormat);
        return locale.replace(/([:.])s{1,2}/, "").replace(/\s+t+$/, "");
    }
    readonly property bool fahrenheit: weatherSettings.unit === "F"
    readonly property list<string> zones: clockSettings.zones
    readonly property bool wantsTray: settings.effective.runtime.tray
    readonly property list<SystemTrayItem> trayItems: wantsTray
        ? SystemTray.items.values.filter(item => item.status !== Status.Passive) : []
    readonly property list<NetworkDevice> networkDevices: Networking.devices.values
    readonly property list<Network> activeNetworks: networkDevices.reduce((active, device) =>
        active.concat(device.networks.values.filter(network => network.connected)), [])
    readonly property BluetoothAdapter bluetooth: Bluetooth.defaultAdapter
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool microphoneActive: source?.audio?.muted === false
        && microphoneLinks.linkGroups.some(link => link.source === source && link.state === PwLinkState.Active)
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: (battery?.ready ?? false) && battery.isPresent && battery.type === UPowerDeviceType.Battery
    readonly property bool lowBattery: hasBattery && UPower.onBattery && battery.percentage <= 0.15
    readonly property string terminal: ["foot", "kitty", "alacritty", "xterm"].find(
        name => platform.executableAvailable(name)) ?? ""
    readonly property bool hasNetworkSettings: platform.executableAvailable("nm-connection-editor")
        || (terminal !== "" && platform.executableAvailable("nmtui"))
    readonly property bool hasBluetoothSettings: platform.executableAvailable("blueman-manager")
        || (terminal !== "" && platform.executableAvailable("bluetoothctl"))

    readonly property bool runningOnBattery: UPower.onBattery
    property int networkViews: 0

    Instantiator {
        model: systemState.networkDevices.filter(device => device.type === DeviceType.Wifi)
        delegate: Binding {
            required property WifiDevice modelData
            target: modelData
            property: "scannerEnabled"
            value: true
            when: systemState.networkViews > 0 && Networking.wifiEnabled
        }
    }

    readonly property alias backlight: backlight
    readonly property var outputAudio: sink?.ready && sink.audio
        ? ({ node: sink, volume: sink.audio.volume, muted: sink.audio.muted }) : null
    readonly property var inputAudio: source?.ready && source.audio
        ? ({ node: source, muted: source.audio.muted }) : null
    property var previousOutputAudio: null
    property var previousInputAudio: null
    property int previousBrightness: -1

    signal levelChanged(kind: string, value: real, muted: bool)

    onOutputAudioChanged: {
        const previous = previousOutputAudio;
        previousOutputAudio = outputAudio;
        if (previous && (!outputAudio || previous.node !== outputAudio.node))
            levelChanged("volume", -1, false);
        else if (previous && previous.muted !== outputAudio.muted && settings.effective.osd.mute)
            levelChanged("mute", outputAudio.volume, outputAudio.muted);
        else if (previous && previous.volume !== outputAudio.volume)
            levelChanged("volume", outputAudio.volume, outputAudio.muted);
    }

    onInputAudioChanged: {
        const previous = previousInputAudio;
        previousInputAudio = inputAudio;
        if (previous && (!inputAudio || previous.node !== inputAudio.node))
            levelChanged("microphone", -1, false);
        else if (previous && previous.muted !== inputAudio.muted)
            levelChanged("microphone", source.audio.volume, inputAudio.muted);
    }

    Backlight {
        id: backlight
        tools: platform
        forcePolling: systemState.settings.effective.runtime.brightnessPoll
        onBrightnessChanged: {
            const previous = systemState.previousBrightness;
            systemState.previousBrightness = brightness;
            if (previous >= 0)
                systemState.levelChanged("brightness", brightness >= 0 ? brightness / 100 : -1, false);
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    SessionTools { id: platform }
    Weather { id: forecastClient }

    function configureWeather(): void {
        forecastClient.configure(weatherSettings.enabled ? weatherSettings.location : "", fahrenheit,
            weatherSettings.forecastDays);
    }

    onWeatherSettingsChanged: Qt.callLater(configureWeather)
    Component.onCompleted: Qt.callLater(configureWeather)

    PwObjectTracker { objects: [systemState.sink, systemState.source].filter(node => node !== null) }

    PwNodeLinkTracker { id: microphoneLinks; node: systemState.source }

    function weatherCondition(code: int): string {
        if (code === 0)
            return qsTr("Clear");
        if (code <= 3)
            return qsTr("Cloudy");
        if (code === 45 || code === 48)
            return qsTr("Fog");
        if (code >= 95)
            return qsTr("Thunderstorms");
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return qsTr("Snow");
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82))
            return qsTr("Rain");
        return qsTr("Unknown conditions");
    }

    function networkSettings(): void {
        if (platform.executableAvailable("nm-connection-editor"))
            Quickshell.execDetached(["nm-connection-editor"]);
        else if (hasNetworkSettings)
            Quickshell.execDetached([terminal, "-e", "nmtui"]);
    }

    function bluetoothSettings(): void {
        if (platform.executableAvailable("blueman-manager"))
            Quickshell.execDetached(["blueman-manager"]);
        else if (hasBluetoothSettings)
            Quickshell.execDetached([terminal, "-e", "bluetoothctl", "--agent", "KeyboardDisplay"]);
    }

}

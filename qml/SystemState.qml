pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Limbus.Core

Item {
    id: state

    readonly property alias tools: platform
    readonly property alias clock: clock
    readonly property alias weather: weather
    readonly property string timeFormat: {
        const mode = Quickshell.env("LIMBUS_CLOCK_FORMAT");
        if (mode === "12")
            return "h:mm AP";
        if (mode === "24")
            return "HH:mm";
        const locale = Qt.locale().timeFormat(Locale.ShortFormat);
        return locale.replace(/([:.])s{1,2}/, "").replace(/\s+t+$/, "");
    }
    readonly property bool fahrenheit: Quickshell.env("LIMBUS_WEATHER_UNIT") === "F"
    readonly property list<string> zones: (Quickshell.env("LIMBUS_TIME_ZONES") || "").split(",")
        .map(zone => zone.trim()).filter(zone => zone).slice(0, 8)
    readonly property bool wantsTray: Quickshell.env("LIMBUS_TRAY") === "1"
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
    readonly property bool hasBrightnessTool: platform.executableAvailable("brightnessctl")
    readonly property string terminal: ["foot", "kitty", "alacritty", "xterm"].find(
        name => platform.executableAvailable(name)) ?? ""
    readonly property bool hasNetworkSettings: platform.executableAvailable("nm-connection-editor")
        || (terminal !== "" && platform.executableAvailable("nmtui"))
    readonly property bool hasBluetoothSettings: platform.executableAvailable("blueman-manager")
        || (terminal !== "" && platform.executableAvailable("bluetoothctl"))

    readonly property bool runningOnBattery: UPower.onBattery
    property int networkViews: 0

    Instantiator {
        model: state.networkDevices.filter(device => device.type === DeviceType.Wifi)
        delegate: Binding {
            required property WifiDevice modelData
            target: modelData
            property: "scannerEnabled"
            value: true
            when: state.networkViews > 0 && Networking.wifiEnabled
        }
    }

    property string backlight: ""
    property int brightness: -1
    property string brightnessError: ""

    SystemClock { id: clock; precision: SystemClock.Minutes }
    SessionTools { id: platform }
    Weather {
        id: weather
        Component.onCompleted: configure(Quickshell.env("LIMBUS_WEATHER_LOCATION") ?? "", state.fahrenheit)
    }

    PwObjectTracker { objects: [state.sink, state.source].filter(node => node !== null) }

    PwNodeLinkTracker { id: microphoneLinks; node: state.source }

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

    function refreshBrightness(): void {
        if (hasBrightnessTool && !readBrightness.running && !writeBrightness.running)
            readBrightness.running = true;
    }

    function changeBrightness(value: int): void {
        if (!backlight || writeBrightness.running || readBrightness.running)
            return;
        brightnessError = "";
        writeBrightness.command = ["brightnessctl", "-c", "backlight", "-d", backlight, "set",
            Math.max(1, Math.min(100, value)) + "%"];
        writeBrightness.running = true;
    }

    Process {
        id: readBrightness
        command: ["brightnessctl", "-c", "backlight", "-m"]
        stdout: StdioCollector { id: reading; waitForEnd: true }
        onExited: (code, status) => {
            const values = reading.text.trim().split(",");
            const percentage = values[3] ?? "";
            const valid = code === 0 && values[1] === "backlight" && /^\d{1,3}%$/.test(percentage);
            state.backlight = valid ? values[0] : "";
            state.brightness = valid ? parseInt(percentage, 10) : -1;
        }
    }

    Process {
        id: writeBrightness
        onExited: (code, status) => {
            if (code !== 0)
                state.brightnessError = qsTr("Brightness change was denied or the device disappeared.");
            Qt.callLater(state.refreshBrightness);
        }
    }

    Component.onCompleted: refreshBrightness()
}

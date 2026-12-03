pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Limbus.Core

Item {
    id: backlight

    required property SessionTools tools
    readonly property bool supported: tools.executableAvailable("brightnessctl")
    readonly property bool monitorSupported: tools.executableAvailable("udevadm")
    property string device: ""
    property int maximum: 0
    property int brightness: -1
    property string error: ""
    property bool rediscover: false

    function refresh(): void {
        if (!supported)
            return;
        if (device)
            level.reload();
        else if (!discovery.running)
            discovery.running = true;
    }

    function topologyChanged(): void {
        device = "";
        brightness = -1;
        if (discovery.running)
            rediscover = true;
        else
            refresh();
    }

    function setBrightness(target: string, value: int): void {
        if (!device || device !== target || writeBrightness.running)
            return;
        error = "";
        writeBrightness.command = ["brightnessctl", "-c", "backlight", "-d", device, "set",
            Math.max(1, Math.min(100, value)) + "%"];
        writeBrightness.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: discovery
        command: ["brightnessctl", "-c", "backlight", "-m"]
        stdout: StdioCollector { id: reading; waitForEnd: true }
        onExited: (code, status) => {
            if (backlight.rediscover) {
                backlight.rediscover = false;
                Qt.callLater(backlight.refresh);
                return;
            }
            const values = reading.text.trim().split(",");
            const name = values[0] ?? "";
            const maximum = Number(values[4] ?? "");
            if (code === 0 && values[1] === "backlight" && /^[A-Za-z0-9_][A-Za-z0-9_.-]*$/.test(name)
                && Number.isInteger(maximum) && maximum > 0 && maximum <= 2147483647) {
                backlight.maximum = maximum;
                backlight.device = name;
            }
        }
    }

    FileView {
        id: level

        path: backlight.device ? "/sys/class/backlight/" + backlight.device + "/actual_brightness" : ""
        preload: path !== ""
        blockLoading: false
        blockAllReads: false
        printErrors: false
        onLoaded: {
            const raw = text().trim();
            backlight.brightness = backlight.device && /^\d+$/.test(raw) && Number(raw) <= backlight.maximum
                ? Math.round(Number(raw) * 100 / backlight.maximum) : -1;
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound && backlight.brightness >= 0)
                backlight.topologyChanged();
            else
                backlight.brightness = -1;
        }
    }

    Process {
        id: events

        running: backlight.supported && backlight.monitorSupported
        command: ["udevadm", "monitor", "--kernel", "--subsystem-match=backlight"]
        stdout: SplitParser {
            onRead: line => {
                const event = /^KERNEL\[[^\]]+\]\s+(add|remove|change)\s+(\S+)\s+\(backlight\)/.exec(line.trim());
                if (!event)
                    return;
                if (event[1] === "change" && backlight.device) {
                    if (event[2].endsWith("/" + backlight.device) && !eventRead.running)
                        eventRead.start();
                } else {
                    topologyRead.restart();
                }
            }
        }
    }

    Timer {
        id: topologyRead
        interval: 120
        onTriggered: backlight.topologyChanged()
    }

    Timer {
        id: eventRead
        interval: 80
        onTriggered: backlight.refresh()
    }

    Timer {
        // shortcut: re-read slowly when kernel events are unavailable, remove when the driver reports changes.
        interval: 3000
        repeat: true
        running: backlight.device !== "" && (!events.running || Quickshell.env("LIMBUS_BRIGHTNESS_POLL") === "1")
        onTriggered: backlight.refresh()
    }

    Process {
        id: writeBrightness
        onExited: (code, status) => {
            if (code !== 0)
                backlight.error = qsTr("Brightness change was denied or the device disappeared.");
            Qt.callLater(backlight.refresh);
        }
    }
}

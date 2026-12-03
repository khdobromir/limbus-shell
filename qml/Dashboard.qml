pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import "adapters"

Flickable {
    id: dashboard

    required property VisualStyle visualStyle
    required property SystemState system
    required property HyprlandState desktop
    required property MediaState media
    required property NotificationState notices
    required property list<string> overflow
    required property string page
    required property bool pinned

    signal dismissed()
    signal widgetSelected(string kind)
    signal trayMenuChanged(icon: Item, visible: bool)
    required property string screenName
    required property string screenDescription
    required property bool internalScreen
    required property size screenSize

    contentWidth: width
    contentHeight: body.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    onPageChanged: contentY = 0

    Basic.ScrollBar.vertical: Basic.ScrollBar {
        policy: dashboard.contentHeight > dashboard.height ? Basic.ScrollBar.AsNeeded : Basic.ScrollBar.AlwaysOff
    }

    Column {
        id: body

        x: dashboard.visualStyle.spacing
        width: Math.max(0, dashboard.width - 2 * x)
        topPadding: dashboard.visualStyle.spacing
        bottomPadding: topPadding
        spacing: dashboard.visualStyle.spacing

        FrameButton {
            width: body.width
            visible: dashboard.pinned
            visualStyle: dashboard.visualStyle
            text: qsTr("Close dashboard")
            onClicked: dashboard.dismissed()
        }

        Loader {
            width: body.width
            sourceComponent: {
                switch (dashboard.page) {
                case "calendar": return calendarPage;
                case "indicators": return indicatorsPage;
                case "weather": return weatherPage;
                case "tray": return trayPage;
                case "keyboard": return keyboardPage;
                case "network": return networkPage;
                case "bluetooth": return bluetoothPage;
                case "display": return displayPage;
                case "power": return powerPage;
                default: return audioPage;
                }
            }
        }
    }

    Component {
        id: indicatorsPage

        Column {
            spacing: 4

            Repeater {
                model: dashboard.overflow

                BarWidget {
                    required property string modelData

                    kind: modelData
                    visualStyle: dashboard.visualStyle
                    desktop: dashboard.desktop
                    system: dashboard.system
                    media: dashboard.media
                    notices: dashboard.notices
                    compact: false
                    width: body.width
                    onSelected: kind => dashboard.widgetSelected(kind)
                    onTrayMenuChanged: (icon, shown) => dashboard.trayMenuChanged(icon, shown)
                }
            }
        }
    }

    Component {
        id: calendarPage
        CalendarPane { visualStyle: dashboard.visualStyle; system: dashboard.system }
    }

    Component {
        id: weatherPage
        WeatherPane { visualStyle: dashboard.visualStyle; system: dashboard.system }
    }

    Component {
        id: trayPage
        Column {
            spacing: dashboard.visualStyle.spacing

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: !dashboard.system.wantsTray ? qsTr("Tray disabled in this launch.")
                    : dashboard.system.trayItems.length === 0 ? qsTr("No tray items") : qsTr("System tray")
                font.bold: true
            }

            Flow {
                width: parent.width
                spacing: dashboard.visualStyle.spacing
                Repeater {
                    model: dashboard.system.trayItems
                    TrayIcon {
                        id: trayIcon
                        required property SystemTrayItem modelData
                        width: 34
                        height: 34
                        visualStyle: dashboard.visualStyle
                        trayItem: modelData
                        onMenuVisibilityChanged: visible => dashboard.trayMenuChanged(trayIcon, visible)
                    }
                }
            }
        }
    }

    Component {
        id: keyboardPage
        Column {
            spacing: dashboard.visualStyle.spacing

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: dashboard.desktop.keyboards.length ? qsTr("Keyboard layouts") : qsTr("No keyboard information")
                font.bold: true
            }

            Repeater {
                model: dashboard.desktop.keyboards
                Column {
                    id: keyboardRow
                    required property var modelData
                    width: body.width
                    spacing: 2

                    DrawerText {
                        visualStyle: dashboard.visualStyle
                        text: keyboardRow.modelData.name
                        color: dashboard.visualStyle.muted
                    }

                    FrameButton {
                        width: keyboardRow.width
                        visualStyle: dashboard.visualStyle
                        text: keyboardRow.modelData.active_keymap
                        enabled: keyboardRow.modelData.layout.includes(",")
                        onClicked: dashboard.desktop.switchKeyboard(keyboardRow.modelData.name,
                            keyboardRow.modelData.address)
                    }
                }
            }

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: dashboard.desktop.keyboardError
                visible: text !== ""
                color: dashboard.visualStyle.urgent
            }
        }
    }

    Component {
        id: networkPage
        NetworkControls { visualStyle: dashboard.visualStyle; system: dashboard.system }
    }

    Component {
        id: bluetoothPage
        Column {
            spacing: dashboard.visualStyle.spacing

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: dashboard.system.bluetooth?.name || qsTr("Bluetooth unavailable")
                font.bold: true
            }

            FrameButton {
                property BluetoothAdapter pressedAdapter
                property bool enableAdapter

                width: parent.width
                visualStyle: dashboard.visualStyle
                visible: dashboard.system.bluetooth !== null
                text: dashboard.system.bluetooth?.enabled ? qsTr("Turn Bluetooth off") : qsTr("Turn Bluetooth on")

                onPressed: {
                    pressedAdapter = dashboard.system.bluetooth;
                    enableAdapter = pressedAdapter?.enabled === false;
                }
                onClicked: {
                    if (pressedAdapter && pressedAdapter === dashboard.system.bluetooth
                        && pressedAdapter.enabled !== enableAdapter)
                        pressedAdapter.enabled = enableAdapter;
                }
            }

            Repeater {
                model: dashboard.system.bluetooth?.devices.values.filter(device => device.paired || device.connected) ?? []
                FrameButton {
                    required property BluetoothDevice modelData
                    width: body.width
                    visualStyle: dashboard.visualStyle
                    enabled: !modelData.blocked && (dashboard.system.bluetooth?.enabled ?? false)
                    text: modelData.connected ? qsTr("Disconnect %1").arg(modelData.name)
                        : qsTr("Connect %1").arg(modelData.name)
                    property BluetoothDevice pressedDevice
                    property bool connectDevice

                    onPressed: {
                        pressedDevice = modelData;
                        connectDevice = !modelData.connected;
                    }
                    onClicked: {
                        if (!pressedDevice || pressedDevice !== modelData || modelData.blocked
                            || modelData.adapter !== dashboard.system.bluetooth || !modelData.adapter?.enabled
                            || modelData.connected === connectDevice)
                            return;
                        if (connectDevice)
                            modelData.connect();
                        else
                            modelData.disconnect();
                    }
                }
            }

            FrameButton {
                width: parent.width
                visualStyle: dashboard.visualStyle
                text: qsTr("Bluetooth pairing")
                enabled: dashboard.system.hasBluetoothSettings
                onClicked: dashboard.system.bluetoothSettings()
            }
        }
    }

    component BrightnessButton: FrameButton {
        required property int step
        property string pressedDevice

        visualStyle: dashboard.visualStyle
        onPressed: pressedDevice = dashboard.system.backlight.device
        onClicked: dashboard.system.backlight.setBrightness(pressedDevice,
            dashboard.system.backlight.brightness + step)
    }

    Component {
        id: displayPage
        Column {
            spacing: dashboard.visualStyle.spacing
            Component.onCompleted: {
                if (dashboard.internalScreen)
                    dashboard.system.backlight.refresh();
            }

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: qsTr("%1 · %2 × %3").arg(dashboard.screenDescription || dashboard.screenName)
                    .arg(dashboard.screenSize.width).arg(dashboard.screenSize.height)
            }

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: dashboard.internalScreen && dashboard.system.backlight.brightness >= 0
                    ? qsTr("Backlight · %1%").arg(dashboard.system.backlight.brightness) : qsTr("Backlight unavailable for this output")
            }

            Row {
                width: parent.width
                spacing: dashboard.visualStyle.spacing
                visible: dashboard.internalScreen && dashboard.system.backlight.brightness >= 0

                BrightnessButton { text: "−"; description: qsTr("Decrease brightness"); step: -5 }
                BrightnessButton { text: "+"; description: qsTr("Increase brightness"); step: 5 }
            }

            DrawerText {
                visualStyle: dashboard.visualStyle
                text: dashboard.system.backlight.error
                color: dashboard.visualStyle.urgent
                visible: text !== ""
            }
        }
    }

    Component {
        id: powerPage
        PowerControls {
            visualStyle: dashboard.visualStyle
            system: dashboard.system
            desktop: dashboard.desktop
        }
    }

    Component {
        id: audioPage
        AudioControls { visualStyle: dashboard.visualStyle; system: dashboard.system }
    }
}

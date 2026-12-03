pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Networking

Column {
    id: pane

    required property VisualStyle visualStyle
    required property SystemState system
    property string failure: ""

    spacing: visualStyle.spacing

    Component.onCompleted: system.networkViews += 1
    Component.onDestruction: {
        if (system)
            system.networkViews -= 1;
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: Networking.backend === NetworkBackendType.NetworkManager
            ? qsTr("Network · %1").arg(NetworkConnectivity.toString(Networking.connectivity))
            : qsTr("NetworkManager unavailable")
        font.bold: true
    }

    FrameButton {
        width: pane.width
        visualStyle: pane.visualStyle
        text: Networking.wifiEnabled ? qsTr("Turn Wi-Fi off") : qsTr("Turn Wi-Fi on")
        visible: Networking.backend === NetworkBackendType.NetworkManager
            && pane.system.networkDevices.some(device => device.type === DeviceType.Wifi)
        enabled: Networking.wifiHardwareEnabled
        property bool enableWifi

        onPressed: enableWifi = !Networking.wifiEnabled
        onClicked: {
            if (visible && enabled && Networking.wifiEnabled !== enableWifi)
                Networking.wifiEnabled = enableWifi;
        }
    }

    Repeater {
        model: pane.system.networkDevices

        Column {
            id: adapter
            required property NetworkDevice modelData

            readonly property list<Network> networks: modelData.networks.values.filter(network => network.name)
                .sort((left, right) => Number(right.connected) - Number(left.connected))
            width: pane.width
            spacing: Math.max(2, pane.visualStyle.spacing / 2)

            DrawerText {
                visualStyle: pane.visualStyle
                text: qsTr("%1 · %2").arg(DeviceType.toString(adapter.modelData.type)).arg(adapter.modelData.name)
            }

            Repeater {
                model: adapter.networks
                FrameButton {
                    id: connection
                    required property Network modelData

                    readonly property WifiNetwork wifi: modelData as WifiNetwork
                    readonly property bool canConnect: modelData.known || wifi?.security === WifiSecurityType.Open
                    width: adapter.width
                    visualStyle: pane.visualStyle
                    text: modelData.stateChanging ? qsTr("%1 · Working…").arg(modelData.name)
                        : modelData.connected ? qsTr("Disconnect %1").arg(modelData.name) : modelData.name
                    checked: modelData.connected
                    enabled: !modelData.stateChanging && (modelData.connected || canConnect
                        || pane.system.hasNetworkSettings)
                    property Network pressedNetwork
                    property string operation

                    onPressed: {
                        pressedNetwork = modelData;
                        operation = modelData.connected ? "disconnect" : canConnect ? "connect" : "settings";
                    }
                    onClicked: {
                        if (!pressedNetwork || modelData !== pressedNetwork || modelData.stateChanging
                            || adapter.modelData.networks.indexOf(modelData) < 0
                            || modelData.connected !== (operation === "disconnect"))
                            return;
                        pane.failure = "";
                        if (operation === "disconnect")
                            modelData.disconnect();
                        else if (operation === "connect" && canConnect)
                            modelData.connect();
                        else if (operation === "settings" && pane.system.hasNetworkSettings)
                            pane.system.networkSettings();
                    }

                    Connections {
                        target: connection.modelData
                        function onConnectionFailed(reason: int): void {
                            pane.failure = qsTr("%1 · %2").arg(connection.modelData.name)
                                .arg(ConnectionFailReason.toString(reason));
                        }
                    }
                }
            }
        }
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: pane.failure
        visible: text !== ""
        color: pane.visualStyle.urgent
    }

    FrameButton {
        width: pane.width
        visualStyle: pane.visualStyle
        text: qsTr("Network settings")
        enabled: pane.system.hasNetworkSettings
        onClicked: pane.system.networkSettings()
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: qsTr("Use NetworkManager settings to enter credentials. Install a connection editor or nmtui and a terminal if needed.")
    }
}

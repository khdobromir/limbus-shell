pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower

Column {
    id: pane

    required property VisualStyle visualStyle
    required property SystemState system

    property string pending: ""
    property string failure: ""

    spacing: visualStyle.spacing
    Component.onCompleted: system.tools.checkPowerActions()

    function actionName(action: string): string {
        return action === "Reboot" ? qsTr("Restart") : qsTr("Shut down");
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: pane.system.hasBattery ? qsTr("Battery · %1% · %2")
            .arg(Math.round(pane.system.battery.percentage * 100))
            .arg(UPowerDeviceState.toString(pane.system.battery.state)) : qsTr("No battery information")
        color: pane.system.lowBattery ? pane.visualStyle.urgent : pane.visualStyle.foreground
    }

    DrawerText {
        readonly property real remaining: pane.system.hasBattery
            ? pane.system.runningOnBattery ? pane.system.battery.timeToEmpty : pane.system.battery.timeToFull : 0
        visualStyle: pane.visualStyle
        visible: remaining > 0
        text: qsTr("Approx. %1 h %2 min").arg(Math.floor(remaining / 3600)).arg(Math.floor(remaining % 3600 / 60))
    }

    Repeater {
        model: pane.system.tools.powerProfilesAvailable ? PowerProfiles.hasPerformanceProfile
            ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
            : [PowerProfile.PowerSaver, PowerProfile.Balanced] : []
        FrameButton {
            required property int modelData
            width: pane.width
            visualStyle: pane.visualStyle
            text: PowerProfile.toString(modelData)
            checked: PowerProfiles.profile === modelData
            onClicked: PowerProfiles.profile = modelData
        }
    }

    Repeater {
        model: pane.system.tools.powerActions
        FrameButton {
            required property string modelData
            width: pane.width
            visualStyle: pane.visualStyle
            text: pane.actionName(modelData)
            visible: pane.pending === ""
            onClicked: pane.pending = modelData
        }
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: qsTr("%1 this computer?").arg(pane.actionName(pane.pending))
        visible: pane.pending !== ""
        color: pane.visualStyle.urgent
    }

    FrameButton {
        width: pane.width
        visualStyle: pane.visualStyle
        text: qsTr("Confirm %1").arg(pane.actionName(pane.pending))
        visible: pane.pending !== ""
        onClicked: {
            const action = pane.pending;
            pane.pending = "";
            pane.failure = "";
            pane.system.tools.requestPowerAction(action);
        }
    }

    FrameButton {
        width: pane.width
        visualStyle: pane.visualStyle
        text: qsTr("Cancel")
        visible: pane.pending !== ""
        onClicked: pane.pending = ""
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: pane.failure
        color: pane.visualStyle.urgent
        visible: text !== ""
    }

    Connections {
        target: pane.system.tools
        function onPowerActionFailed(message: string): void {
            pane.failure = message;
        }
    }
}

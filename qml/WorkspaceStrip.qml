pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Hyprland
import "adapters"

Item {
    id: strip

    required property VisualStyle visualStyle
    required property HyprlandState desktop
    required property list<HyprlandWorkspace> workspaces
    required property HyprlandWorkspace activeWorkspace

    readonly property int capacity: Math.floor(width / 30)
    readonly property bool overflow: workspaces.length > capacity
    readonly property bool showCount: overflow && capacity >= 2
    readonly property int slots: Math.min(workspaces.length, capacity - (showCount ? 1 : 0))
    readonly property int activeIndex: workspaces.indexOf(activeWorkspace)
    readonly property int start: Math.max(0, Math.min(activeIndex - Math.floor(slots / 2), workspaces.length - slots))
    readonly property bool urgentOverflow: showCount && workspaces.some((workspace, index) =>
        (index < start || index >= start + slots) && workspace.urgent)
    property real wheelRemainder: 0

    Row {
        anchors.centerIn: parent

        Repeater {
            model: strip.slots

            Basic.Button {
                id: pill

                required property int index
                readonly property HyprlandWorkspace workspace: strip.workspaces[strip.start + index] ?? null
                readonly property bool selected: workspace !== null && workspace === strip.activeWorkspace
                readonly property color ink: workspace?.urgent ? strip.visualStyle.urgent
                    : selected || workspace?.toplevels.values.length > 0
                        ? strip.visualStyle.foreground : strip.visualStyle.muted
                property HyprlandWorkspace pressedWorkspace

                width: 30
                height: strip.height
                enabled: workspace !== null
                text: workspace?.name ?? ""
                hoverEnabled: true

                contentItem: Text {
                    text: pill.text
                    textFormat: Text.PlainText
                    font.pixelSize: Math.min(11, Math.max(1, pill.height - 2))
                    font.bold: pill.selected
                    color: pill.ink
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                padding: 2

                background: Rectangle {
                    visible: pill.hovered || pill.selected || pill.workspace?.urgent === true
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: height / 2
                    border.color: pill.workspace?.urgent ? strip.visualStyle.urgent : strip.visualStyle.accent
                    border.width: pill.selected || pill.workspace?.urgent ? 1 : 0
                    color: pill.hovered ? strip.visualStyle.hover : "transparent"
                }

                onPressed: pressedWorkspace = workspace
                onClicked: {
                    if (pressedWorkspace === workspace)
                        strip.desktop.activate(workspace);
                }
            }
        }

        Text {
            visible: strip.showCount
            width: 30
            height: strip.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Math.min(10, Math.max(1, height - 2))
            color: strip.urgentOverflow ? strip.visualStyle.urgent : strip.visualStyle.muted
            text: "+" + (strip.workspaces.length - strip.slots)
            elide: Text.ElideRight
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton

        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x;
            if (delta * strip.wheelRemainder < 0)
                strip.wheelRemainder = 0;
            strip.wheelRemainder += delta;
            const steps = Math.trunc(strip.wheelRemainder / 120);
            if (!steps)
                return;
            strip.wheelRemainder %= 120;
            const index = Math.max(0, Math.min(strip.workspaces.length - 1, strip.activeIndex - steps));
            if (index !== strip.activeIndex)
                strip.desktop.activate(strip.workspaces[index] ?? null);
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "adapters"

Item {
    id: strip

    required property VisualStyle visualStyle
    required property HyprlandState desktop
    required property list<HyprlandWorkspace> workspaces
    required property HyprlandWorkspace activeWorkspace
    required property HyprlandToplevel focusedWindow

    readonly property DesktopEntry application: desktop.desktopEntry(focusedWindow)
    readonly property int slotHeight: 28
    readonly property int slotWidth: Math.min(width, 32)
    readonly property bool showWindow: focusedWindow !== null && height >= 2 * slotHeight
    readonly property int capacity: Math.max(0, Math.floor(height / slotHeight) - (showWindow ? 1 : 0))
    readonly property bool overflow: workspaces.length > capacity
    readonly property bool showCount: overflow && capacity >= 2
    readonly property int slots: Math.min(workspaces.length, capacity - (showCount ? 1 : 0))
    readonly property int activeIndex: workspaces.indexOf(activeWorkspace)
    readonly property int start: Math.max(0, Math.min(activeIndex - Math.floor(slots / 2), workspaces.length - slots))
    readonly property bool urgentOverflow: showCount && workspaces.some((workspace, index) =>
        (index < start || index >= start + slots) && workspace.urgent)
    property real wheelRemainder: 0

    Column {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter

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

                width: strip.slotWidth
                height: strip.slotHeight
                enabled: workspace !== null
                focusPolicy: Qt.NoFocus
                text: workspace?.name ?? ""
                hoverEnabled: true

                contentItem: Text {
                    text: pill.text
                    textFormat: Text.PlainText
                    font.pixelSize: 12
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
                    radius: strip.visualStyle.componentRadius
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
            width: strip.slotWidth
            height: strip.slotHeight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 11
            color: strip.urgentOverflow ? strip.visualStyle.urgent : strip.visualStyle.muted
            text: qsTr("+%1").arg(strip.workspaces.length - strip.slots)
            elide: Text.ElideRight
        }

        Item {
            visible: strip.showWindow
            width: strip.slotWidth
            height: strip.slotHeight
            Accessible.role: Accessible.StaticText
            Accessible.name: strip.desktop.windowName(strip.focusedWindow, strip.application)

            IconImage {
                id: appIcon

                anchors.centerIn: parent
                implicitSize: Math.min(18, strip.slotWidth)
                source: strip.application?.icon ? Quickshell.iconPath(strip.application.icon, true) : ""
            }

            Loader {
                anchors.centerIn: parent
                active: appIcon.status !== Image.Ready
                width: Math.min(18, strip.slotWidth)
                height: width
                sourceComponent: FrameGlyph {
                    name: "window"
                    ink: strip.visualStyle.muted
                }
            }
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

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: control

    required property VisualStyle visualStyle
    required property PwNode node
    required property string label

    spacing: 2

    DrawerText {
        Layout.fillWidth: true
        visualStyle: control.visualStyle
        text: control.node?.ready
            ? qsTr("%1 · %2%").arg(control.label).arg(Math.round(control.node.audio.volume * 100))
            : qsTr("%1 unavailable").arg(control.label)
    }

    RowLayout {
        Layout.fillWidth: true
        visible: control.node?.audio !== null && (control.node?.ready ?? false)

        Basic.Slider {
            id: volume
            Layout.fillWidth: true
            Layout.minimumWidth: 24
            from: 0
            to: 1
            stepSize: 0.01
            value: control.node?.ready ? Math.min(1, control.node.audio.volume) : 0
            palette.mid: control.visualStyle.border
            palette.highlight: control.visualStyle.accent
            Accessible.name: control.label

            property PwNode gestureNode

            onPressedChanged: {
                if (pressed)
                    gestureNode = control.node;
                else
                    gestureNode = null;
            }

            onMoved: {
                const target = pressed ? gestureNode : control.node;
                if (target?.ready && target.audio)
                    target.audio.volume = value;
            }
        }

        FrameButton {
            visualStyle: control.visualStyle
            text: control.node?.audio?.muted ? qsTr("Unmute") : qsTr("Mute")
            enabled: control.node?.ready ?? false
            property PwNode pressedNode
            property bool muteNode

            onPressed: {
                pressedNode = control.node;
                muteNode = pressedNode?.audio?.muted === false;
            }
            onClicked: {
                if (pressedNode?.ready && pressedNode.audio && pressedNode === control.node)
                    pressedNode.audio.muted = muteNode;
            }
        }
    }
}

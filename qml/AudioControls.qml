pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire

Column {
    id: audio

    required property VisualStyle visualStyle
    required property SystemState system
    property bool devices: true
    property bool mixer: true
    readonly property list<PwNode> nodes: Pipewire.nodes.values.filter(node => node.audio && !node.isStream)
    readonly property list<PwNode> streams: mixer ? Pipewire.nodes.values.filter(
        node => node.audio && node.type === PwNodeType.AudioOutStream).slice(0, 12) : []

    spacing: visualStyle.spacing

    VolumeControl {
        width: audio.width
        visualStyle: audio.visualStyle
        node: audio.system.sink
        label: node?.description || qsTr("Output")
    }

    VolumeControl {
        width: audio.width
        visualStyle: audio.visualStyle
        node: audio.system.source
        label: node?.description || qsTr("Input")
    }

    Repeater {
        model: audio.devices ? audio.nodes : []
        FrameButton {
            required property PwNode modelData
            width: audio.width
            visualStyle: audio.visualStyle
            text: modelData.description || modelData.nickname || modelData.name
            checked: modelData === (modelData.isSink ? audio.system.sink : audio.system.source)
            onClicked: {
                if (Pipewire.nodes.indexOf(modelData) < 0)
                    return;
                if (modelData.isSink)
                    Pipewire.preferredDefaultAudioSink = modelData;
                else
                    Pipewire.preferredDefaultAudioSource = modelData;
            }
        }
    }

    PwObjectTracker { objects: audio.streams }

    Repeater {
        model: audio.streams
        VolumeControl {
            required property PwNode modelData
            width: audio.width
            visualStyle: audio.visualStyle
            node: modelData
            label: modelData.name || qsTr("Application")
        }
    }
}

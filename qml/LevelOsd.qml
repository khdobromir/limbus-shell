pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

ColumnLayout {
    id: osd

    required property VisualStyle visualStyle
    required property string kind
    required property real level
    required property bool muted

    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: osd.visualStyle.spacing

        FrameGlyph {
            name: osd.kind === "brightness" ? "brightness"
                : osd.kind === "microphone" ? osd.muted ? "mic-off" : "mic"
                    : osd.muted ? "mute" : "volume"
            ink: osd.muted ? osd.visualStyle.muted : osd.visualStyle.accent
        }

        Text {
            Layout.fillWidth: true
            text: osd.kind === "brightness" ? qsTr("Brightness")
                : osd.kind === "microphone" ? qsTr("Microphone") : qsTr("Output volume")
            textFormat: Text.PlainText
            font: osd.visualStyle.headingFont
            color: osd.visualStyle.foreground
            elide: Text.ElideRight
        }

        Text {
            text: osd.muted ? qsTr("Muted") : qsTr("%1%").arg(Math.round(osd.level * 100))
            textFormat: Text.PlainText
            font: osd.visualStyle.textFont
            color: osd.visualStyle.muted
        }
    }

    Basic.ProgressBar {
        Layout.fillWidth: true
        value: osd.muted ? 0 : Math.max(0, Math.min(1, osd.level))
        palette.dark: osd.visualStyle.accent
        palette.midlight: osd.visualStyle.border
        Accessible.name: qsTr("Level")
    }
}

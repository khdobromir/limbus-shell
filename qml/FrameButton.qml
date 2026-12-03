pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Widgets

Basic.Button {
    id: button

    required property VisualStyle visualStyle
    property url image
    property string glyph
    property bool glyphWithText: false
    property string description: text
    property bool compact: false
    property color ink: visualStyle.foreground

    font: visualStyle.textFont
    hoverEnabled: true
    padding: compact ? 2 : visualStyle.spacing
    implicitHeight: Math.max(28, contentItem.implicitHeight + 2 * padding)
    Accessible.name: description
    Basic.ToolTip.visible: hovered && compact && description !== ""
    Basic.ToolTip.text: description
    Basic.ToolTip.delay: 650

    contentItem: Item {
        implicitWidth: Math.max(button.glyph || button.image.toString() ? 18 : 0,
            label.visible ? label.implicitWidth : 0)
        implicitHeight: label.visible && symbol.active ? 30 : icon.visible || symbol.active ? 18 : label.implicitHeight

        IconImage {
            id: icon
            anchors.centerIn: parent
            visible: button.image.toString() !== "" && status !== Image.Error
            source: button.image
            implicitSize: Math.min(20, parent.width, parent.height)
        }

        Loader {
            id: symbol
            anchors.horizontalCenter: parent.horizontalCenter
            y: label.visible ? Math.max(0, (parent.height - height - label.height) / 2)
                : (parent.height - height) / 2
            active: !icon.visible && button.glyph !== ""
            width: Math.min(label.visible ? 15 : 18, parent.width, parent.height)
            height: width
            sourceComponent: FrameGlyph {
                name: button.glyph
                ink: button.enabled ? button.ink : button.visualStyle.muted
            }
        }

        Text {
            id: label
            width: parent.width
            y: symbol.active ? symbol.y + symbol.height : 0
            height: symbol.active ? implicitHeight : parent.height
            visible: !icon.visible && (!symbol.active || button.glyphWithText)
            text: button.text
            textFormat: Text.PlainText
            font: button.font
            color: button.enabled ? button.ink : button.visualStyle.muted
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    background: Rectangle {
        radius: button.visualStyle.componentRadius
        color: button.down || button.checked ? button.visualStyle.selected
            : button.hovered ? button.visualStyle.hover : button.compact ? "transparent" : button.visualStyle.surface
        border.width: button.visualFocus ? 1 : 0
        border.color: button.visualStyle.accent
    }
}

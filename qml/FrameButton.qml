import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell.Widgets

Basic.Button {
    id: button

    required property VisualStyle visualStyle
    property url image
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
        implicitWidth: icon.visible ? 18 : label.implicitWidth
        implicitHeight: icon.visible ? 18 : label.implicitHeight

        IconImage {
            id: icon
            anchors.centerIn: parent
            visible: button.image.toString() !== "" && status !== Image.Error
            source: button.image
            implicitSize: Math.min(20, parent.width, parent.height)
        }

        Text {
            id: label
            anchors.fill: parent
            visible: !icon.visible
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

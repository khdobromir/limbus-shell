import QtQuick

Text {
    required property VisualStyle visualStyle

    width: parent.width
    font: visualStyle.textFont
    color: visualStyle.foreground
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
}

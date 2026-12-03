pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

ColumnLayout {
    id: field

    required property VisualStyle visualStyle
    required property var specification
    required property var value
    required property var runningValue
    property string overrideName
    signal edited(var value)
    signal focused(Item item)

    spacing: 2

    DrawerText {
        Layout.fillWidth: true
        visualStyle: field.visualStyle
        font.bold: true
        text: field.specification.label
    }

    Loader {
        Layout.fillWidth: true
        enabled: field.overrideName === ""
        sourceComponent: {
            if (field.specification.options)
                return choice;
            switch (field.specification.kind) {
            case "bool": return toggle;
            case "opacity": return slider;
            default: return input;
            }
        }
    }

    DrawerText {
        Layout.fillWidth: true
        visualStyle: field.visualStyle
        color: field.visualStyle.muted
        visible: text !== ""
        text: field.overrideName !== "" ? qsTr("Controlled by %1").arg(field.overrideName)
            : field.specification.restart ? (field.runningValue !== field.value
                ? qsTr("Restart required · currently %1").arg(field.runningValue) : qsTr("Applies after restart")) : ""
    }

    Component {
        id: toggle
        Basic.Switch {
            id: control
            Accessible.name: field.specification.label
            text: checked ? qsTr("On") : qsTr("Off")
            checked: field.value === true
            onToggled: field.edited(checked)
            onActiveFocusChanged: if (activeFocus) field.focused(control)
        }
    }

    Component {
        id: choice
        Basic.ComboBox {
            id: control
            Accessible.name: field.specification.label
            model: field.specification.options
            textRole: "label"
            valueRole: "value"
            currentIndex: field.specification.options.findIndex(option => option.value === field.value)
            onActivated: field.edited(currentValue)
            onActiveFocusChanged: if (activeFocus) field.focused(control)
        }
    }

    Component {
        id: slider

        RowLayout {
            Basic.Slider {
                id: control
                Layout.fillWidth: true
                Accessible.name: field.specification.label
                from: field.specification.minimum
                to: 1
                stepSize: 0.01
                value: field.value
                onMoved: field.edited(Math.round(value * 100) / 100)
                onActiveFocusChanged: if (activeFocus) field.focused(control)
            }
            Rectangle {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                radius: field.visualStyle.componentRadius
                color: field.visualStyle.withAlpha(field.visualStyle.foreground, field.value)
                border.color: field.visualStyle.border
            }
            DrawerText {
                visualStyle: field.visualStyle
                text: qsTr("%1%").arg(Math.round(field.value * 100))
            }
        }
    }

    Component {
        id: input

        RowLayout {
            Basic.TextField {
                id: control
                Layout.fillWidth: true
                Accessible.name: field.specification.label
                placeholderText: field.specification.hint ?? ""
                selectByMouse: true
                Binding {
                    target: control
                    property: "text"
                    value: Array.isArray(field.value) ? field.value.join(", ") : String(field.value)
                    when: !control.activeFocus
                    restoreMode: Binding.RestoreNone
                }
                inputMethodHints: field.specification.kind === "integer" ? Qt.ImhDigitsOnly : Qt.ImhNone

                onTextEdited: {
                    switch (field.specification.kind) {
                    case "integer":
                        field.edited(text.trim() ? Number(text) : NaN);
                        break;
                    case "zones":
                        field.edited(text.split(",").map(zone => zone.trim()).filter(zone => zone !== ""));
                        break;
                    default:
                        field.edited(text);
                    }
                }
                onActiveFocusChanged: if (activeFocus) field.focused(control)
            }

            Rectangle {
                visible: field.specification.kind === "color"
                readonly property bool validColor: /^#[0-9a-f]{6}$/i.test(control.text)
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                radius: field.visualStyle.componentRadius
                color: validColor ? control.text : field.visualStyle.surface
                border.color: field.visualStyle.border
            }
        }
    }
}

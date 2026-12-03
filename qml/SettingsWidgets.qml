pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

ColumnLayout {
    id: widgets

    required property VisualStyle visualStyle
    required property list<string> ids
    required property var arrangement
    required property var defaults
    signal edited(var changes)
    signal focused(Item item)

    readonly property list<string> groups: ["upper", "middle", "lower"]
    readonly property list<string> groupLabels: [qsTr("Upper"), qsTr("Middle"), qsTr("Lower")]
    readonly property string selected: selector.currentValue ?? ""
    readonly property int group: groups.findIndex(name => arrangement[name].includes(selected))
    readonly property list<string> members: group >= 0 ? arrangement[groups[group]] : []
    readonly property int position: members.indexOf(selected)

    function label(id: string): string {
        switch (id) {
        case "clock": return qsTr("Clock");
        case "weather": return qsTr("Weather");
        case "media": return qsTr("Media");
        case "tray-item": return qsTr("First tray item");
        case "tray": return qsTr("System tray");
        case "keyboard": return qsTr("Keyboard layout");
        case "notifications": return qsTr("Notifications");
        case "network": return qsTr("Network");
        case "bluetooth": return qsTr("Bluetooth");
        case "audio": return qsTr("Audio");
        case "brightness": return qsTr("Brightness");
        case "battery": return qsTr("Battery");
        case "power": return qsTr("Power");
        default: return id;
        }
    }

    function moveTo(index: int): void {
        const changes = {};
        for (const group of groups)
            changes[group] = arrangement[group].filter(id => id !== selected);
        if (index < groups.length)
            changes[groups[index]].push(selected);
        edited(changes);
    }

    function moveBy(step: int): void {
        const order = members.slice();
        const [item] = order.splice(position, 1);
        order.splice(position + step, 0, item);
        edited({ [groups[group]]: order });
    }

    DrawerText {
        Layout.fillWidth: true
        visualStyle: widgets.visualStyle
        text: qsTr("The launcher and workspace strip are always available. Move a widget to a group to position it in the bar.")
    }

    Basic.ComboBox {
        id: selector
        Layout.fillWidth: true
        Accessible.name: qsTr("Widget")
        model: widgets.ids.map(id => ({ label: widgets.label(id), value: id }))
        textRole: "label"
        valueRole: "value"
        onActiveFocusChanged: if (activeFocus) widgets.focused(selector)
    }

    Basic.ComboBox {
        id: groupSelector
        Layout.fillWidth: true
        Accessible.name: qsTr("Widget group")
        model: [...widgets.groupLabels, qsTr("Unassigned")]
        currentIndex: widgets.group >= 0 ? widgets.group : widgets.groups.length
        onActivated: index => widgets.moveTo(index)
        onActiveFocusChanged: if (activeFocus) widgets.focused(groupSelector)
    }

    Basic.Switch {
        id: visibilityToggle
        text: qsTr("Show widget")
        enabled: widgets.group >= 0
        checked: enabled && !widgets.arrangement.hidden.includes(widgets.selected)
        onToggled: {
            const hidden = widgets.arrangement.hidden.filter(id => id !== widgets.selected);
            if (!checked)
                hidden.push(widgets.selected);
            widgets.edited({ hidden: hidden });
        }
        onActiveFocusChanged: if (activeFocus) widgets.focused(visibilityToggle)
    }

    Flow {
        Layout.fillWidth: true
        spacing: 4

        FrameButton {
            id: moveUp
            visualStyle: widgets.visualStyle
            enabled: widgets.position > 0
            text: qsTr("Move up")
            onClicked: widgets.moveBy(-1)
            onActiveFocusChanged: if (activeFocus) widgets.focused(moveUp)
        }

        FrameButton {
            id: moveDown
            visualStyle: widgets.visualStyle
            enabled: widgets.position >= 0 && widgets.position + 1 < widgets.members.length
            text: qsTr("Move down")
            onClicked: widgets.moveBy(1)
            onActiveFocusChanged: if (activeFocus) widgets.focused(moveDown)
        }
    }

    FrameButton {
        id: resetArrangement

        Layout.fillWidth: true
        visualStyle: widgets.visualStyle
        text: qsTr("Restore default arrangement")
        onClicked: widgets.edited({
            upper: widgets.defaults.upper, middle: widgets.defaults.middle,
            lower: widgets.defaults.lower, hidden: widgets.defaults.hidden
        })
        onActiveFocusChanged: if (activeFocus) widgets.focused(resetArrangement)
    }

    Repeater {
        model: widgets.groups

        DrawerText {
            required property string modelData
            required property int index

            Layout.fillWidth: true
            visualStyle: widgets.visualStyle
            text: qsTr("%1 · %2").arg(widgets.groupLabels[index]).arg(
                widgets.arrangement[modelData].map(id => widgets.label(id)).join(", ") || qsTr("Empty"))
        }
    }
}

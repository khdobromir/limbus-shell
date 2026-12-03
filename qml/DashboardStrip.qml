pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "adapters"

ColumnLayout {
    id: strip

    required property VisualStyle visualStyle
    required property SystemState system
    required property MediaState media
    required property HyprlandState desktop
    required property NotificationState notices
    required property var bar

    signal selected(string widget)
    signal overflowRequested()
    signal trayMenuChanged(icon: Item, visible: bool)

    readonly property list<string> priority: ["network", "audio", "battery", "notifications"]
    readonly property var groups: [bar.upper, bar.middle, bar.lower].map(group => group.filter(isAvailable))
    readonly property list<string> widgets: groups.reduce((ordered, group) => ordered.concat(group), [])
    readonly property int slot: Math.max(22, Math.min(30, Math.floor(height / 10)))
    readonly property int capacity: Math.max(0, Math.floor((height
        - extraHeight("clock") - extraHeight("battery")) / slot))
    readonly property list<string> shown: {
        if (widgets.length <= capacity)
            return widgets;
        const pinned = priority.filter(kind => widgets.includes(kind));
        const count = capacity > pinned.length ? capacity - 1 : capacity;
        return [...pinned, ...widgets.filter(kind => !pinned.includes(kind))].slice(0, count);
    }
    readonly property list<string> overflow: widgets.filter(kind => !shown.includes(kind))

    spacing: 0

    function extraHeight(kind: string): int {
        return (kind === "clock" || kind === "battery") && widgets.includes(kind) ? 12 : 0;
    }

    function isAvailable(kind: string): bool {
        if (bar.hidden.includes(kind))
            return false;
        switch (kind) {
        case "battery": return system.hasBattery;
        case "tray-item": return system.trayItems.length > 0;
        case "weather": return system.weatherSettings.enabled;
        case "media": return system.settings.effective.media.indicator;
        default: return true;
        }
    }

    component Group: Column {
        id: group

        required property int groupIndex
        Layout.fillWidth: true

        Repeater {
            model: strip.groups[group.groupIndex].filter(kind => strip.shown.includes(kind))

            BarWidget {
                required property string modelData
                kind: modelData
                visualStyle: strip.visualStyle
                system: strip.system
                media: strip.media
                desktop: strip.desktop
                notices: strip.notices
                width: strip.width
                height: strip.slot + strip.extraHeight(kind)
                onSelected: kind => strip.selected(kind)
                onTrayMenuChanged: (icon, shown) => strip.trayMenuChanged(icon, shown)
            }
        }
    }

    Group { groupIndex: 0 }
    Item { Layout.fillHeight: true }
    Group { groupIndex: 1 }
    Item { Layout.fillHeight: true }
    Group { groupIndex: 2 }

    FrameButton {
        Layout.fillWidth: true
        Layout.preferredHeight: strip.slot
        Layout.minimumHeight: 0
        visible: strip.overflow.length > 0 && strip.capacity > strip.shown.length
        visualStyle: strip.visualStyle
        compact: true
        focusPolicy: Qt.NoFocus
        text: "…"
        description: qsTr("More system indicators")
        onClicked: strip.overflowRequested()
    }
}

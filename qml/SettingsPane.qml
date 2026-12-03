pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Limbus.Core

Basic.Pane {
    id: pane

    required property Configuration configuration
    required property VisualStyle visualStyle
    required property bool opened
    signal dismissed()

    property var draft: ({})
    property int baseRevision: configuration.revision
    property bool saving: false
    property bool confirmReset: false
    property int resetRevision: 0
    readonly property bool dirty: Object.keys(draft).length > 0
    readonly property bool conflict: dirty && baseRevision !== configuration.revision
    readonly property bool canApply: opened && dirty && !conflict && !configuration.busy && !confirmReset

    readonly property list<string> categories: [qsTr("Appearance"), qsTr("Layout"), qsTr("Motion"),
        qsTr("Widgets"), qsTr("Clock and weather"), qsTr("Media"), qsTr("Notifications and OSD")]

    padding: 0
    background: null
    font: visualStyle.textFont
    palette {
        window: pane.visualStyle.background
        base: pane.visualStyle.surface
        button: pane.visualStyle.surface
        buttonText: pane.visualStyle.foreground
        text: pane.visualStyle.foreground
        windowText: pane.visualStyle.foreground
        highlight: pane.visualStyle.accent
        highlightedText: pane.visualStyle.background
        mid: pane.visualStyle.border
        midlight: pane.visualStyle.hover
        dark: pane.visualStyle.accent
    }

    Component.onCompleted: if (opened) category.forceActiveFocus()
    onOpenedChanged: if (opened) category.forceActiveFocus()
    Keys.onEscapePressed: dismissed()

    function group(name: string): var {
        return Object.assign({}, configuration.requested[name], draft[name]);
    }

    function edit(name: string, changes: var): void {
        if (!dirty)
            baseRevision = configuration.revision;
        draft = Object.assign({}, draft, { [name]: Object.assign({}, draft[name], changes) });
    }

    function apply(reset: bool): void {
        saving = true;
        if (!configuration.save(reset ? resetRevision : baseRevision, reset ? {} : draft, reset)) {
            saving = false;
            confirmReset = false;
        }
    }

    function reveal(item: Item): void {
        const y = item.mapToItem(form, 0, 0).y;
        if (y < scroll.contentY)
            scroll.contentY = y;
        else if (y + item.height > scroll.contentY + scroll.height)
            scroll.contentY = Math.min(scroll.contentHeight - scroll.height, y + item.height - scroll.height);
    }

    Shortcut {
        sequence: "Ctrl+Return"
        enabled: pane.canApply
        onActivated: pane.apply(false)
    }

    Connections {
        target: pane.configuration

        function onStatusChanged(): void {
            if (pane.saving && !pane.configuration.busy) {
                pane.saving = false;
                pane.confirmReset = false;
                if (pane.configuration.saveError === "")
                    pane.draft = {};
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: pane.visualStyle.spacing
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            Basic.ComboBox {
                id: category
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                Accessible.name: qsTr("Settings category")
                model: pane.categories
                KeyNavigation.backtab: pane.confirmReset ? cancelReset : resetButton
                onActivated: scroll.contentY = 0
            }

            FrameButton {
                visualStyle: pane.visualStyle
                compact: true
                text: qsTr("Close")
                onClicked: pane.dismissed()
            }
        }

        DrawerText {
            Layout.fillWidth: true
            visualStyle: pane.visualStyle
            text: pane.configuration.error || pane.configuration.saveError
                || (pane.conflict ? qsTr("Configuration changed on disk. Discard edits to use the current values.")
                    : pane.configuration.restartPending.length > 0 ? qsTr("Restart required · %1").arg(
                        pane.configuration.restartPending.join(", ")) : "")
            visible: text !== ""
            color: pane.configuration.error || pane.configuration.saveError || pane.conflict
                ? pane.visualStyle.urgent : pane.visualStyle.muted
        }

        Flickable {
            id: scroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: form.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            enabled: !pane.saving && !pane.confirmReset
            Basic.ScrollBar.vertical: Basic.ScrollBar { policy: Basic.ScrollBar.AsNeeded }

            ColumnLayout {
                id: form
                width: Math.max(0, scroll.width - pane.visualStyle.spacing)
                spacing: pane.visualStyle.spacing

                Loader {
                    Layout.fillWidth: true
                    active: category.currentIndex === 3
                    sourceComponent: SettingsWidgets {
                        visualStyle: pane.visualStyle
                        ids: pane.configuration.widgets
                        arrangement: pane.group("bar")
                        defaults: pane.configuration.defaultBar
                        onEdited: changes => pane.edit("bar", changes)
                        onFocused: item => pane.reveal(item)
                    }
                }

                Repeater {
                    model: pages.fields(category.currentIndex)

                    SettingsField {
                        required property var modelData

                        Layout.fillWidth: true
                        visualStyle: pane.visualStyle
                        specification: modelData
                        value: pane.group(modelData.group)[modelData.key]
                        runningValue: pane.configuration.effective[modelData.group][modelData.key]
                        overrideName: pane.configuration.overrides[modelData.group]?.[modelData.key] ?? ""
                        onEdited: value => pane.edit(modelData.group, { [modelData.key]: value })
                        onFocused: item => pane.reveal(item)
                    }
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 4

            FrameButton {
                visualStyle: pane.visualStyle
                compact: true
                text: qsTr("Apply")
                visible: !pane.confirmReset
                enabled: pane.canApply
                onClicked: pane.apply(false)
            }

            FrameButton {
                visualStyle: pane.visualStyle
                compact: true
                text: qsTr("Discard edits")
                visible: !pane.confirmReset && pane.dirty
                enabled: !pane.saving
                onClicked: pane.draft = {}
            }

            FrameButton {
                id: resetButton

                visualStyle: pane.visualStyle
                compact: true
                text: pane.confirmReset ? qsTr("Restore all defaults") : qsTr("Reset…")
                enabled: !pane.configuration.busy
                KeyNavigation.tab: pane.confirmReset ? cancelReset : category
                onClicked: {
                    if (pane.confirmReset)
                        pane.apply(true);
                    else {
                        pane.resetRevision = pane.configuration.revision;
                        pane.confirmReset = true;
                    }
                }
            }

            FrameButton {
                id: cancelReset

                visualStyle: pane.visualStyle
                compact: true
                text: qsTr("Cancel")
                visible: pane.confirmReset
                enabled: !pane.saving
                KeyNavigation.tab: category
                onClicked: pane.confirmReset = false
            }
        }
    }

    QtObject {
        id: pages

        function choice(value: string, label: string): var { return { value: value, label: label }; }

        function field(group: string, key: string, label: string, kind: string, extra: var): var {
            return Object.assign({ group: group, key: key, label: label, kind: kind }, extra);
        }

        function fields(category: int): var {
            switch (category) {
            case 0:
                return [
                    field("appearance", "theme", qsTr("Theme"), "", { options: [
                        choice("standalone", qsTr("Standalone")), choice("omarchy", qsTr("Omarchy")),
                        choice("custom", qsTr("Custom palette")) ] }),
                    field("appearance", "material", qsTr("Material"), "", { restart: true, options: [
                        choice("solid", qsTr("Solid")), choice("glass", qsTr("Liquid Glass")) ] }),
                    field("appearance", "glassOpacity", qsTr("Glass opacity"), "opacity", { minimum: 0.1 }),
                    field("appearance", "outlineOpacity", qsTr("Glass outline opacity"), "opacity", { minimum: 0 }),
                    field("appearance", "fontFamily", qsTr("Font family"), "", { hint: qsTr("System font") }),
                    field("appearance", "textSize", qsTr("Text size in px (0 for system)"), "integer"),
                    field("appearance", "controlRadius", qsTr("Control corner radius"), "integer"),
                    field("appearance", "background", qsTr("Custom background"), "color", { hint: "#RRGGBB" }),
                    field("appearance", "foreground", qsTr("Custom foreground"), "color", { hint: "#RRGGBB" }),
                    field("appearance", "accent", qsTr("Custom accent"), "color", { hint: "#RRGGBB" }),
                    field("appearance", "muted", qsTr("Custom secondary text"), "color", { hint: "#RRGGBB" }),
                    field("appearance", "border", qsTr("Custom border"), "color", { hint: "#RRGGBB" }),
                    field("appearance", "urgent", qsTr("Custom urgent color"), "color", { hint: "#RRGGBB" })
                ];
            case 1:
                return [
                    field("frame", "primaryWidth", qsTr("Primary bar width"), "integer"),
                    field("frame", "edgeThickness", qsTr("Auxiliary edge thickness"), "integer"),
                    field("frame", "radius", qsTr("Inner corner radius"), "integer"),
                    field("frame", "drawerDepth", qsTr("Drawer depth"), "integer"),
                    field("frame", "drawerLength", qsTr("Drawer length"), "integer"),
                    field("bar", "workspaceSlots", qsTr("Maximum workspace slots"), "integer"),
                    field("bar", "focusedWindow", qsTr("Focused-window icon"), "bool"),
                    field("runtime", "tray", qsTr("Host system tray"), "bool", { restart: true }),
                    field("runtime", "brightnessPoll", qsTr("Poll brightness for drivers without events"), "bool")
                ];
            case 2:
                return [
                    field("motion", "enabled", qsTr("Animate sections"), "bool"),
                    field("motion", "expandMs", qsTr("Expansion in ms"), "integer"),
                    field("motion", "collapseMs", qsTr("Collapse in ms"), "integer"),
                    field("motion", "hoverMs", qsTr("Hover activation delay in ms"), "integer"),
                    field("motion", "leaveMs", qsTr("Pointer-leave delay in ms"), "integer")
                ];
            case 4:
                return [
                    field("clock", "format", qsTr("Clock format"), "", { options: [choice("locale", qsTr("System locale")),
                        choice("12", qsTr("12-hour")), choice("24", qsTr("24-hour")) ] }),
                    field("clock", "zones", qsTr("World clocks (comma-separated IANA zones)"), "zones",
                        { hint: "UTC, Asia/Tokyo" }),
                    field("clock", "firstDay", qsTr("First day of week"), "", { options: [choice("locale", qsTr("System locale")),
                        choice("monday", qsTr("Monday")), choice("sunday", qsTr("Sunday")) ] }),
                    field("weather", "enabled", qsTr("Enable weather"), "bool"),
                    field("weather", "location", qsTr("Weather coordinates sent to Open-Meteo"), "", { hint: "48.86, 2.35" }),
                    field("weather", "unit", qsTr("Temperature unit"), "", { options: [
                        choice("C", qsTr("Celsius")), choice("F", qsTr("Fahrenheit")) ] }),
                    field("weather", "forecastDays", qsTr("Forecast days"), "integer")
                ];
            case 5:
                return [
                    field("media", "indicator", qsTr("Compact media indicator"), "bool"),
                    field("media", "selection", qsTr("When no player is selected manually"), "", { options: [
                        choice("playing", qsTr("Prefer a playing player")), choice("stable", qsTr("Keep the current player")) ] })
                ];
            case 6:
                return [
                    field("notifications", "server", qsTr("Host notification service"), "bool", { restart: true }),
                    field("notifications", "dnd", qsTr("Do Not Disturb"), "bool"),
                    field("notifications", "banners", qsTr("Show banners"), "bool"),
                    field("notifications", "criticalBypassDnd", qsTr("Allow critical banners during Do Not Disturb"), "bool"),
                    field("notifications", "historyLimit", qsTr("Notification history limit"), "integer"),
                    field("notifications", "bannerMs", qsTr("Banner duration in ms"), "integer"),
                    field("osd", "enabled", qsTr("Show level OSD"), "bool"),
                    field("osd", "durationMs", qsTr("OSD duration in ms"), "integer"),
                    field("osd", "volume", qsTr("Volume OSD"), "bool"),
                    field("osd", "mute", qsTr("Output mute OSD"), "bool"),
                    field("osd", "microphone", qsTr("Microphone OSD"), "bool"),
                    field("osd", "brightness", qsTr("Brightness OSD"), "bool")
                ];
            default: return [];
            }
        }
    }
}

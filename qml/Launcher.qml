pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Limbus.Core
import "LauncherSearch.js" as Search
import "adapters"

FocusScope {
    id: launcher

    required property VisualStyle visualStyle
    required property LauncherCatalog catalog
    required property HyprlandState desktop
    required property bool opened

    signal dismissed()
    signal dashboardRequested(string page)
    signal mediaRequested()
    signal settingsRequested()

    readonly property bool commandMode: catalog.isCommand(query.text)
    readonly property var applications: catalog.applications.map(application => ({
        id: application.id,
        title: application.title,
        detail: application.detail || qsTr("Application"),
        icon: application.icon,
        name: application.title.toLowerCase(),
        terms: [application.id, application.detail, application.terms].join(" ").toLowerCase()
    }))
    readonly property var windows: desktop.windows.filter(window => desktop.windowSelector(window)).map(window => {
        const address = desktop.windowSelector(window);
        const application = desktop.desktopEntry(window);
        const title = desktop.windowName(window, application);
        const workspace = window.workspace?.name ?? window.workspace?.address ?? "";
        const appName = application?.name || window.wayland?.appId || window.lastIpcObject.class || "";
        return {
            id: address, title, window,
            detail: workspace ? qsTr("Window · %1 · %2").arg(appName).arg(workspace)
                : qsTr("Window · %1").arg(appName),
            icon: application?.icon ?? "",
            name: title.toLowerCase(),
            terms: [appName, workspace, window.workspace?.id].join(" ").toLowerCase()
        };
    })
    readonly property var matches: commandMode ? [] : Search.rank(applications.concat(windows), query.text, 40)
    property string selectedId: ""
    property int pendingRequest: 0
    property string error: ""

    enabled: opened
    focus: true

    Component.onCompleted: focusSearch()
    onVisibleChanged: focusSearch()
    onOpenedChanged: {
        if (opened) {
            focusSearch();
        } else {
            pendingRequest = 0;
            query.clear();
        }
    }

    function focusSearch(): void {
        if (visible && opened)
            query.forceActiveFocus();
    }

    Keys.onEscapePressed: dismissed()

    function activate(result: var): void {
        if (!opened || pendingRequest !== 0)
            return;
        error = "";
        if (commandMode) {
            pendingRequest = catalog.launchCommand(query.text);
            if (!pendingRequest)
                error = qsTr("Enter a command, or wait for the previous launch.");
        } else if (result?.window) {
            const window = result.window;
            if (desktop.windowSelector(window) === result.id) {
                dismissed();
                Qt.callLater(desktop.focus, window);
            }
        } else if (result) {
            if (result.id.startsWith("address:")) {
                error = qsTr("This window has closed.");
                return;
            }
            pendingRequest = catalog.launchApplication(result.id);
            if (!pendingRequest)
                error = qsTr("Wait for the previous launch.");
        }
    }

    function choose(delta: int): void {
        if (results.count <= 0)
            return;
        const index = Math.max(0, Math.min(results.count - 1, results.currentIndex + delta));
        selectedId = matches[index].id;
        results.positionViewAtIndex(index, ListView.Contain);
    }

    Connections {
        target: launcher.catalog
        function onLaunchFinished(request: int, failure: string): void {
            if (!launcher.opened || request !== launcher.pendingRequest)
                return;
            launcher.pendingRequest = 0;
            if (failure)
                launcher.error = failure;
            else
                launcher.dismissed();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: launcher.visualStyle.spacing
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            Basic.TextField {
                id: query

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                font: launcher.visualStyle.textFont
                color: launcher.visualStyle.foreground
                placeholderTextColor: launcher.visualStyle.muted
                selectionColor: launcher.visualStyle.accent
                selectedTextColor: launcher.visualStyle.background
                selectByMouse: true
                placeholderText: qsTr("Search · > for commands")
                maximumLength: 4096
                Accessible.name: launcher.commandMode ? qsTr("Command") : qsTr("Application and window search")

                background: Rectangle {
                    radius: launcher.visualStyle.componentRadius
                    color: launcher.visualStyle.surface
                    border.color: launcher.commandMode ? launcher.visualStyle.urgent : launcher.visualStyle.accent
                }

                onTextChanged: {
                    launcher.error = "";
                    launcher.selectedId = "";
                }

                onAccepted: launcher.activate(launcher.matches[results.currentIndex])
                Keys.onUpPressed: launcher.choose(-1)
                Keys.onDownPressed: launcher.choose(1)
                Keys.onEscapePressed: launcher.dismissed()
            }

            FrameButton {
                visualStyle: launcher.visualStyle
                compact: true
                Layout.preferredWidth: 28
                glyph: "close"
                description: qsTr("Close launcher")
                onClicked: launcher.dismissed()
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: query.text.length === 0
            spacing: 4

            Repeater {
                model: [
                    { title: qsTr("Dashboard"), page: "audio" },
                    { title: qsTr("Network"), page: "network" },
                    { title: qsTr("Power"), page: "power" }
                ]

                FrameButton {
                    required property var modelData
                    visualStyle: launcher.visualStyle
                    compact: true
                    width: implicitWidth + 6
                    text: modelData.title
                    onClicked: launcher.dashboardRequested(modelData.page)
                }
            }

            FrameButton {
                visualStyle: launcher.visualStyle
                compact: true
                width: implicitWidth + 6
                text: qsTr("Settings")
                onClicked: launcher.settingsRequested()
            }

            FrameButton {
                visualStyle: launcher.visualStyle
                compact: true
                width: implicitWidth + 6
                text: qsTr("Media")
                onClicked: launcher.mediaRequested()
            }
        }

        DrawerText {
            Layout.fillWidth: true
            visualStyle: launcher.visualStyle
            color: launcher.visualStyle.urgent
            text: launcher.error
            visible: text !== ""
        }

        RowLayout {
            Layout.fillWidth: true
            visible: launcher.commandMode && launcher.error === ""

            DrawerText {
                Layout.fillWidth: true
                visualStyle: launcher.visualStyle
                text: qsTr("Command mode. Use double quotes for arguments with spaces.")
                color: launcher.visualStyle.muted
            }

            FrameButton {
                visualStyle: launcher.visualStyle
                text: qsTr("Run")
                enabled: query.text.trim().length > 1 && launcher.pendingRequest === 0
                onClicked: launcher.activate(null)
            }
        }

        DrawerText {
            Layout.fillWidth: true
            visualStyle: launcher.visualStyle
            visible: !launcher.commandMode && results.count === 0
            text: launcher.catalog.loading ? qsTr("Loading applications…") : qsTr("No matching applications or windows")
            color: launcher.visualStyle.muted
        }

        ListView {
            id: results

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !launcher.commandMode
            clip: true
            spacing: 2
            model: launcher.matches
            currentIndex: launcher.selectedId === "" ? (count > 0 ? 0 : -1)
                : launcher.matches.findIndex(item => item.id === launcher.selectedId)
            boundsBehavior: Flickable.StopAtBounds

            Basic.ScrollBar.vertical: Basic.ScrollBar {}

            delegate: Basic.ItemDelegate {
                id: result

                required property int index
                required property var modelData

                property var pressedResult: null

                width: results.width
                height: 36
                padding: 4
                hoverEnabled: true
                Accessible.name: qsTr("%1 · %2").arg(modelData.title).arg(modelData.detail)
                highlighted: ListView.isCurrentItem

                contentItem: RowLayout {
                    IconImage {
                        Layout.preferredWidth: visible ? 20 : 0
                        Layout.preferredHeight: 20
                        visible: source.toString() !== "" && status !== Image.Error
                        implicitSize: 20
                        source: !result.modelData.icon ? "" : result.modelData.icon.startsWith("file:///")
                            ? result.modelData.icon : Quickshell.iconPath(result.modelData.icon, true)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: result.modelData.title
                            textFormat: Text.PlainText
                            font: launcher.visualStyle.textFont
                            color: launcher.visualStyle.foreground
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: result.modelData.detail
                            textFormat: Text.PlainText
                            font.pixelSize: 11
                            color: launcher.visualStyle.muted
                            elide: Text.ElideRight
                        }
                    }
                }

                background: Rectangle {
                    radius: launcher.visualStyle.componentRadius
                    color: result.highlighted ? launcher.visualStyle.selected
                        : result.hovered ? launcher.visualStyle.hover : "transparent"
                }

                onPressed: pressedResult = modelData
                onClicked: {
                    if (pressedResult === modelData)
                        launcher.activate(pressedResult);
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "adapters"

Item {
    id: drawer

    required property VisualStyle visualStyle
    required property HyprlandState desktop
    required property list<HyprlandWorkspace> workspaces
    required property HyprlandWorkspace activeWorkspace
    required property HyprlandWorkspace specialWorkspace
    required property int primaryWidth

    readonly property HyprlandWorkspace displayedWorkspace: specialWorkspace ?? activeWorkspace
    property HyprlandToplevel movingWindow
    readonly property bool moving: movingWindow !== null && movingWindow.workspace === displayedWorkspace

    onMovingChanged: {
        if (!moving)
            movingWindow = null;
    }

    component DrawerButton: Basic.Button {
        id: button

        property bool selected: false
        property bool urgent: false

        font: drawer.visualStyle.textFont
        padding: 4
        hoverEnabled: true

        contentItem: Text {
            text: button.text
            textFormat: Text.PlainText
            font: button.font
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: button.Layout.fillWidth ? Text.AlignLeft : Text.AlignHCenter
            elide: Text.ElideRight
            color: button.urgent ? drawer.visualStyle.urgent
                : button.enabled ? drawer.visualStyle.foreground : drawer.visualStyle.muted
        }

        background: Rectangle {
            radius: drawer.visualStyle.componentRadius
            color: button.hovered ? drawer.visualStyle.hover
                : button.selected ? drawer.visualStyle.selected : drawer.visualStyle.surface
        }
    }

    component WindowButton: DrawerButton {
        required property HyprlandToplevel window
        property HyprlandToplevel pressedWindow

        signal chosen(HyprlandToplevel target)

        onPressed: pressedWindow = window
        onClicked: {
            if (pressedWindow && pressedWindow === window && window.workspace === drawer.displayedWorkspace)
                chosen(window);
        }
    }

    component WindowIconButton: WindowButton {
        id: iconButton

        required property string glyph

        contentItem: FrameGlyph {
            name: iconButton.glyph
            ink: iconButton.enabled ? drawer.visualStyle.foreground : drawer.visualStyle.muted
        }
    }

    RowLayout {
        id: columns

        anchors {
            fill: parent
            leftMargin: drawer.primaryWidth + 4
            topMargin: 4
            bottomMargin: 6
        }
        spacing: 6
        visible: width >= 112 && height >= 55

        ColumnLayout {
            Layout.fillHeight: true
            Layout.preferredWidth: Math.max(46, Math.min(100, columns.width * 0.27))
            Layout.maximumWidth: Layout.preferredWidth
            spacing: 4

            DrawerButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                enabled: drawer.moving
                text: drawer.moving ? qsTr("Cancel") : qsTr("Spaces")
                Accessible.name: drawer.moving ? qsTr("Cancel move") : text
                font.pixelSize: 12
                onClicked: drawer.movingWindow = null
            }

            ListView {
                id: workspaceList

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                reuseItems: true
                spacing: 2
                model: drawer.moving ? drawer.desktop.workspaces : drawer.workspaces

                Basic.ScrollBar.vertical: Basic.ScrollBar {}

                delegate: DrawerButton {
                    id: workspaceButton

                    required property HyprlandWorkspace modelData
                    readonly property int windows: modelData?.toplevels.values.length ?? 0
                    readonly property DesktopEntry application: drawer.moving ? null
                        : drawer.desktop.desktopEntry(modelData?.toplevels.values[0] ?? null)
                    property HyprlandWorkspace pressedWorkspace
                    property HyprlandToplevel pressedMoveSource
                    property bool pressedToMove: false

                    width: workspaceList.width - 6
                    height: 24
                    selected: !drawer.moving && modelData === drawer.activeWorkspace
                    urgent: modelData?.urgent ?? false
                    enabled: modelData !== null && (!drawer.moving || modelData !== drawer.movingWindow.workspace)
                    text: modelData?.name ?? ""
                    Accessible.name: drawer.moving ? text : qsTr("%1, %2 window(s)").arg(text).arg(windows)

                    contentItem: RowLayout {
                        spacing: 3

                        IconImage {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: source.toString() !== ""
                            source: workspaceButton.application?.icon
                                ? Quickshell.iconPath(workspaceButton.application.icon, true) : ""
                        }

                        Text {
                            Layout.fillWidth: true
                            text: workspaceButton.text
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font: drawer.visualStyle.textFont
                            color: workspaceButton.urgent ? drawer.visualStyle.urgent : drawer.visualStyle.foreground
                        }

                        Text {
                            visible: !drawer.moving
                            text: workspaceButton.windows
                            font: drawer.visualStyle.textFont
                            color: drawer.visualStyle.muted
                        }
                    }

                    onPressed: {
                        pressedWorkspace = modelData;
                        pressedToMove = drawer.moving;
                        pressedMoveSource = drawer.movingWindow;
                    }
                    onClicked: {
                        if (!pressedWorkspace || pressedWorkspace !== modelData || pressedToMove !== drawer.moving
                            || pressedMoveSource !== drawer.movingWindow)
                            return;
                        if (drawer.moving) {
                            drawer.desktop.move(drawer.movingWindow, modelData);
                            drawer.movingWindow = null;
                        } else {
                            drawer.desktop.activate(modelData);
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.fillHeight: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: drawer.displayedWorkspace?.name ?? qsTr("Windows")
                font: drawer.visualStyle.textFont
                color: drawer.visualStyle.foreground
            }

            ListView {
                id: windowList

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                reuseItems: true
                spacing: 2
                model: drawer.displayedWorkspace?.toplevels ?? null

                Basic.ScrollBar.vertical: Basic.ScrollBar {}

                Text {
                    anchors.centerIn: parent
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    visible: windowList.count === 0
                    text: qsTr("No windows")
                    font: drawer.visualStyle.textFont
                    color: drawer.visualStyle.muted
                    elide: Text.ElideRight
                }

                delegate: RowLayout {
                    id: windowRow

                    required property HyprlandToplevel modelData
                    readonly property DesktopEntry application: drawer.desktop.desktopEntry(modelData)
                    readonly property string title: drawer.desktop.windowName(modelData, application)
                    readonly property bool fullscreen: (Number(modelData?.lastIpcObject.fullscreen) & 2) !== 0
                        || modelData?.wayland?.fullscreen === true
                    readonly property bool floating: modelData?.lastIpcObject.floating === true

                    width: windowList.width - 6
                    height: 26
                    spacing: 3

                    IconImage {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        visible: windowRow.width >= 102 && source.toString() !== ""
                        source: windowRow.application?.icon ? Quickshell.iconPath(windowRow.application.icon, true) : ""
                    }

                    WindowButton {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.fillHeight: true
                        text: windowRow.title
                        font.pixelSize: 12
                        Accessible.name: windowRow.title
                        selected: windowRow.modelData === drawer.desktop.focusedWindow
                        urgent: windowRow.modelData?.urgent ?? false
                        window: windowRow.modelData
                        onChosen: target => drawer.desktop.focus(target)
                    }

                    Text {
                        visible: (windowRow.fullscreen || windowRow.floating) && windowRow.width >= 140
                        text: windowRow.fullscreen ? qsTr("Full") : qsTr("Float")
                        font.pixelSize: 10
                        color: drawer.visualStyle.foreground
                    }

                    WindowIconButton {
                        Layout.preferredWidth: 27
                        Layout.fillHeight: true
                        enabled: drawer.desktop.workspaces.length > 0
                        glyph: "move"
                        Accessible.name: qsTr("Move %1").arg(windowRow.title)
                        selected: drawer.moving && drawer.movingWindow === windowRow.modelData
                        window: windowRow.modelData
                        onChosen: target => drawer.movingWindow = selected ? null : target
                    }

                    WindowIconButton {
                        Layout.preferredWidth: 27
                        Layout.fillHeight: true
                        glyph: "close"
                        Accessible.name: qsTr("Close %1").arg(windowRow.title)
                        window: windowRow.modelData
                        onChosen: target => drawer.desktop.close(target)
                    }
                }
            }
        }
    }
}

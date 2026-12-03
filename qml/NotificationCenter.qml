pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

ColumnLayout {
    id: center

    required property VisualStyle visualStyle
    required property NotificationState notices
    required property SystemState system
    required property bool expanded
    required property bool pinned
    required property bool enabledAtLaunch
    signal dismissed()

    spacing: visualStyle.spacing

    function readVisible(): void {
        if (expanded)
            notices?.markRead();
    }

    Component.onCompleted: readVisible()
    onExpandedChanged: readVisible()

    Connections {
        target: center.notices
        function onReceivedEntry(entry: NotificationEntry): void { center.readVisible(); }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: qsTr("Notifications")
            textFormat: Text.PlainText
            font: center.visualStyle.headingFont
            color: center.visualStyle.foreground
            elide: Text.ElideRight
        }

        FrameButton {
            Layout.preferredWidth: 28
            visible: center.pinned
            visualStyle: center.visualStyle
            compact: true
            glyph: "close"
            description: qsTr("Close notifications")
            onClicked: center.dismissed()
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: center.notices?.available ?? false
        spacing: 4

        FrameButton {
            visualStyle: center.visualStyle
            text: center.notices?.dnd ? qsTr("DND on") : qsTr("DND off")
            description: qsTr("Do Not Disturb")
            enabled: center.notices?.available === true && !center.notices.settings.busy
            checked: center.notices?.dnd ?? false
            onClicked: center.notices.setDnd(!center.notices.dnd)
        }

        FrameButton {
            visualStyle: center.visualStyle
            text: qsTr("Clear all")
            enabled: (center.notices?.entries.length ?? 0) > 0
            onClicked: center.notices.clear()
        }
    }

    DrawerText {
        Layout.fillWidth: true
        visible: !list.visible
        visualStyle: center.visualStyle
        color: center.visualStyle.muted
        text: center.notices?.available ? qsTr("No notifications")
            : center.enabledAtLaunch ? qsTr("Notification service unavailable") : qsTr("Notifications disabled for this launch")
    }

    ListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true
        model: center.notices?.entries ?? []
        visible: count > 0 && (center.notices?.available ?? false)
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 96
        spacing: center.visualStyle.spacing
        clip: true
        Basic.ScrollBar.vertical: Basic.ScrollBar {}

        delegate: NotificationCard {
            required property NotificationEntry modelData

            width: list.width - 6
            entry: modelData
            now: center.system.clock.date
            visualStyle: center.visualStyle
            onDismissed: {
                if (entry.live)
                    entry.live.dismiss();
                else
                    center.notices.remove(entry);
            }
        }
    }
}

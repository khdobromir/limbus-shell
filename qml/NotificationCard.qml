pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets

ColumnLayout {
    id: card

    required property VisualStyle visualStyle
    required property NotificationEntry entry
    required property date now
    property bool compact: false
    signal dismissed()

    readonly property bool critical: entry.data?.urgency === NotificationUrgency.Critical
    readonly property int age: Math.max(0, Math.floor((now.getTime() - entry.receivedAt) / 60000))
    readonly property string timeLabel: age < 1 ? qsTr("Now") : age < 60
        ? qsTr("%n min ago", "", age) : age < 1440 ? qsTr("%n h ago", "", Math.floor(age / 60))
            : qsTr("%n d ago", "", Math.floor(age / 1440))

    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        FrameGlyph {
            visible: appIcon.status !== Image.Ready
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            name: "bell"
            ink: card.critical ? card.visualStyle.urgent
                : card.entry.unread ? card.visualStyle.accent : card.visualStyle.muted
        }

        IconImage {
            id: appIcon
            visible: status === Image.Ready
            implicitSize: 16
            source: card.entry.data?.icon ? Quickshell.iconPath(card.entry.data.icon, true) : ""
        }

        Text {
            Layout.fillWidth: true
            text: card.entry.data?.application || qsTr("Notification")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: card.visualStyle.headingFont
            color: card.critical ? card.visualStyle.urgent
                : card.entry.unread ? card.visualStyle.accent : card.visualStyle.foreground
        }

        FrameButton {
            Layout.preferredWidth: 28
            visualStyle: card.visualStyle
            compact: true
            glyph: "close"
            description: card.entry.live ? qsTr("Dismiss notification") : qsTr("Remove notification")
            onClicked: card.dismissed()
        }
    }

    DrawerText {
        Layout.fillWidth: true
        visualStyle: card.visualStyle
        visible: text !== ""
        text: card.entry.data?.summary ?? ""
        maximumLineCount: card.compact ? 2 : 4
        elide: Text.ElideRight
    }

    DrawerText {
        Layout.fillWidth: true
        visualStyle: card.visualStyle
        visible: text !== ""
        text: card.entry.data?.body ?? ""
        color: card.visualStyle.muted
        maximumLineCount: card.compact ? 2 : 12
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        visible: !card.compact
        text: card.entry.live ? card.timeLabel : card.entry.closeReason === NotificationCloseReason.Expired
            ? qsTr("%1 · Expired").arg(card.timeLabel)
            : qsTr("%1 · Closed").arg(card.timeLabel)
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 11
        color: card.visualStyle.muted
    }

    Flow {
        id: actionRow

        Layout.fillWidth: true
        visible: !card.entry.data?.limited && card.entry.actions.length > 0
        spacing: 4

        Repeater {
            model: card.compact ? card.entry.actions.slice(0, 2) : card.entry.actions
            FrameButton {
                required property NotificationAction modelData
                property NotificationAction pressedAction
                property var pressNotification

                visualStyle: card.visualStyle
                width: Math.min(implicitWidth, actionRow.width)
                text: modelData.text.slice(0, 80) || qsTr("Open")
                onPressed: {
                    pressedAction = modelData;
                    pressNotification = card.entry.received;
                }
                onClicked: {
                    if (pressedAction && pressedAction === modelData && pressNotification === card.entry.received
                        && card.entry.actions.includes(pressedAction))
                        pressedAction.invoke();
                }
            }
        }
    }
}

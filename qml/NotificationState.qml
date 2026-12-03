pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import Limbus.Core

Item {
    id: state

    required property SessionTools tools
    readonly property bool available: tools.ownsNotifications
    property bool dnd: false
    property list<NotificationEntry> entries: []
    readonly property int unreadCount: entries.filter(entry => entry.unread).length

    signal receivedEntry(entry: NotificationEntry)

    Component.onCompleted: tools.watchNotifications()

    function receive(notification: Notification): void {
        if (entries.length >= 48) {
            const oldest = entries[entries.length - 1];
            entries = entries.slice(0, -1);
            oldest.live?.expire();
            oldest.destroy();
        }
        notification.tracked = true;
        const entry = record.createObject(state, { live: notification }) as NotificationEntry;
        entries = [entry, ...entries];
        entry.refresh();
    }

    function markRead(): void {
        for (const entry of entries)
            entry.unread = false;
    }

    function remove(entry: NotificationEntry): void {
        entries = entries.filter(candidate => candidate !== entry);
        entry.live?.dismiss();
        entry.destroy();
    }

    function clear(): void {
        const previous = entries.slice();
        entries = [];
        for (const entry of previous) {
            entry.live?.dismiss();
            entry.destroy();
        }
    }

    NotificationServer {
        actionsSupported: true
        persistenceSupported: true
        keepOnReload: false
        onNotification: notification => state.receive(notification)
    }

    Component {
        id: record

        NotificationEntry {
            id: entry

            onUpdated: state.receivedEntry(entry)
            onFinished: {
                if (entry.data?.transient && state.entries.includes(entry))
                    state.remove(entry);
            }
        }
    }
}

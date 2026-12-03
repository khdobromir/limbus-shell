pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import Limbus.Core

Item {
    id: state

    required property SessionTools tools
    readonly property bool available: tools.ownsNotifications
    required property Configuration settings
    readonly property var policy: settings.effective.notifications
    readonly property bool dnd: policy?.dnd ?? false
    readonly property int historyLimit: policy?.historyLimit ?? 48
    onHistoryLimitChanged: trim(historyLimit)

    function setDnd(value: bool): void {
        settings.save(settings.revision, { notifications: { dnd: value } });
    }

    function allowsBanner(entry: NotificationEntry): bool {
        return entry !== null && available && (policy?.banners ?? true) && !entry.data?.limited
            && (!dnd || (policy?.criticalBypassDnd && entry.data?.urgency === NotificationUrgency.Critical));
    }
    property list<NotificationEntry> entries: []
    readonly property int unreadCount: entries.filter(entry => entry.unread).length

    signal receivedEntry(entry: NotificationEntry)

    Component.onCompleted: tools.watchNotifications()

    function trim(limit: int): void {
        while (entries.length > limit) {
            const oldest = entries.slice().reverse();
            const victim = oldest.find(entry => !entry.live)
                ?? oldest.find(entry => entry.data?.urgency !== NotificationUrgency.Critical) ?? oldest[0];
            entries = entries.filter(entry => entry !== victim);
            victim.live?.expire();
            victim.destroy();
        }
    }

    function receive(notification: Notification): void {
        trim(historyLimit - 1);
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

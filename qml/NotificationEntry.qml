pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications

QtObject {
    id: entry

    required property Notification live
    property var data: null
    property double receivedAt: 0
    property bool unread: false
    property int closeReason: 0
    property bool interacting: false
    property int remaining: 0
    property double deadline: 0
    readonly property list<NotificationAction> actions: live ? Array.prototype.slice.call(live.actions, 0, 6) : []
    readonly property var received: live ? ({
        application: live.appName.slice(0, 100),
        summary: live.summary.slice(0, 240),
        body: live.body.slice(0, 2000),
        icon: iconName(live.hints["image-path"]) || iconName(live.appIcon),
        urgency: live.urgency,
        transient: live.transient,
        timeout: live.expireTimeout,
        limited: live.image.startsWith("image://qsimage/") || live.appName.length > 4096
            || live.summary.length > 16384 || live.body.length > 65536,
        actionLabels: actions.map(action => action.text.slice(0, 80))
    }) : null

    signal updated()
    signal finished()

    onReceivedChanged: {
        if (received)
            Qt.callLater(refresh);
    }

    function iconName(value: var): string {
        return typeof value === "string" && /^[A-Za-z0-9._+-]{1,128}$/.test(value) ? value : "";
    }

    function snapshot(): bool {
        if (!received || data === received)
            return false;
        data = received;
        receivedAt = Date.now();
        unread = true;
        return true;
    }

    function refresh(): void {
        if (!snapshot())
            return;
        expiry.stop();
        remaining = 0;
        if (data.limited) {
            // The native API exposes the image handle but cannot release its pixels while keeping the notification live.
            Qt.callLater(expireLimited);
        } else if (data.urgency !== NotificationUrgency.Critical && data.timeout !== 0) {
            // Quickshell exposes the D-Bus expiration value in milliseconds.
            remaining = Number.isFinite(data.timeout) && data.timeout > 0
                ? Math.max(1, Math.min(2147483647, Math.round(data.timeout))) : 8000;
            if (!interacting)
                resumeExpiry();
        }
        updated();
    }

    onInteractingChanged: {
        if (interacting && expiry.running) {
            remaining = Math.max(1, Math.min(2147483647, deadline - Date.now()));
            expiry.stop();
        } else if (!interacting) {
            resumeExpiry();
        }
    }

    function resumeExpiry(): void {
        if (!live || remaining <= 0)
            return;
        expiry.interval = remaining;
        deadline = Date.now() + remaining;
        expiry.restart();
    }

    function expireLimited(): void {
        if (received?.limited)
            live.expire();
    }

    readonly property Timer expiry: Timer {
        onTriggered: {
            entry.remaining = 0;
            entry.live?.expire();
        }
    }

    readonly property Connections lifecycle: Connections {
        target: entry.live

        function onClosed(reason: int): void {
            entry.snapshot();
            entry.expiry.stop();
            entry.remaining = 0;
            entry.closeReason = reason;
            entry.live = null;
            entry.finished();
        }
    }
}

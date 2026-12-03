pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Limbus.Core
import "../qml"

ShellRoot {
    SessionTools { id: sessionTools }

    NotificationState { id: notices; tools: sessionTools }

    IpcHandler {
        target: "test"

        function status(): string {
            return JSON.stringify({
                available: notices.available,
                count: notices.entries.length,
                active: notices.entries.filter(entry => entry.live).length,
                unread: notices.entries.filter(entry => entry.unread).length,
                summary: notices.entries[0]?.data.summary ?? "",
                reason: notices.entries[0]?.closeReason ?? 0
            });
        }

        function dismiss(): void { notices.entries[0]?.live?.dismiss(); }
        function invoke(): void { notices.entries[0]?.live?.actions[0]?.invoke(); }
        function clear(): void { notices.clear(); }
    }
}

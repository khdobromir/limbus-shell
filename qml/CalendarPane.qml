pragma ComponentBehavior: Bound

import QtQuick

Column {
    id: calendar

    required property VisualStyle visualStyle
    required property SystemState system

    readonly property date today: system.clock.date
    property date month: new Date(today.getFullYear(), today.getMonth(), 1, 12)
    readonly property int firstDay: system.clockSettings.firstDay === "monday" ? 1
        : system.clockSettings.firstDay === "sunday" ? 0 : Qt.locale().firstDayOfWeek % 7
    readonly property int firstCell: (month.getDay() - firstDay + 7) % 7

    spacing: visualStyle.spacing

    DrawerText {
        visualStyle: calendar.visualStyle
        text: calendar.today.toLocaleDateString(Qt.locale(), Locale.LongFormat)
        font.bold: true
    }

    Row {
        width: parent.width
        spacing: 2

        FrameButton {
            visualStyle: calendar.visualStyle
            compact: true
            width: 26
            text: "‹"
            description: qsTr("Previous month")
            onClicked: calendar.month = new Date(calendar.month.getFullYear(), calendar.month.getMonth() - 1, 1, 12)
        }

        FrameButton {
            visualStyle: calendar.visualStyle
            width: parent.width - 56
            text: Qt.formatDate(calendar.month, width < 104 ? "MMM yyyy" : "MMMM yyyy")
            description: qsTr("Return to today")
            onClicked: calendar.month = new Date(calendar.today.getFullYear(), calendar.today.getMonth(), 1, 12)
        }

        FrameButton {
            visualStyle: calendar.visualStyle
            compact: true
            width: 26
            text: "›"
            description: qsTr("Next month")
            onClicked: calendar.month = new Date(calendar.month.getFullYear(), calendar.month.getMonth() + 1, 1, 12)
        }
    }

    Grid {
        width: parent.width
        columns: 7

        Repeater {
            model: 49
            Text {
                required property int index

                readonly property date day: new Date(calendar.month.getFullYear(), calendar.month.getMonth(),
                    index - 6 - calendar.firstCell, 12)
                readonly property bool marked: index >= 7 && day.toDateString() === calendar.today.toDateString()

                width: calendar.width / 7
                height: 20
                text: index < 7 ? Qt.locale().standaloneDayName((index + calendar.firstDay + 6) % 7 + 1,
                    Locale.NarrowFormat) : day.getDate().toLocaleString(Qt.locale(), "f", 0)
                color: marked ? calendar.visualStyle.accent : index < 7
                    || day.getMonth() !== calendar.month.getMonth() ? calendar.visualStyle.muted
                    : calendar.visualStyle.foreground
                font.pixelSize: 12
                font.bold: marked
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }

    Repeater {
        model: calendar.system.zones
        DrawerText {
            required property string modelData
            visualStyle: calendar.visualStyle
            readonly property string time: calendar.system.tools.worldTime(calendar.today, modelData,
                calendar.system.timeFormat)
            text: time ? qsTr("%1 · %2").arg(modelData).arg(time) : qsTr("Unknown time zone: %1").arg(modelData)
        }
    }
}

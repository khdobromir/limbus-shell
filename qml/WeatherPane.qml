pragma ComponentBehavior: Bound

import QtQuick
import Limbus.Core

Column {
    id: pane

    required property VisualStyle visualStyle
    required property SystemState system
    readonly property Weather weather: system.weather

    spacing: visualStyle.spacing

    function temperature(value: real): string {
        return qsTr("%1°%2").arg(Math.round(value)).arg(system.fahrenheit ? "F" : "C");
    }

    DrawerText {
        visualStyle: pane.visualStyle
        font.bold: true
        text: pane.weather.forecast.temperature === undefined ? qsTr("Weather")
            : qsTr("%1 · %2").arg(pane.temperature(pane.weather.forecast.temperature))
                .arg(pane.system.weatherCondition(pane.weather.forecast.code))
    }

    DrawerText {
        visualStyle: pane.visualStyle
        text: !pane.system.weatherSettings.enabled ? qsTr("Weather is disabled in Settings.")
            : !pane.weather.configured ? qsTr("Choose a location in Settings to see a forecast.")
            : pane.weather.failed ? qsTr("Weather unavailable. Showing the last forecast if available.")
            : pane.weather.busy ? qsTr("Updating…") : ""
        visible: text !== ""
    }

    Repeater {
        model: pane.weather.forecast.days ?? []
        DrawerText {
            required property var modelData
            visualStyle: pane.visualStyle
            text: qsTr("%1 · %2–%3 · %4").arg(Qt.formatDate(modelData.date, "ddd"))
                .arg(pane.temperature(modelData.minimum)).arg(pane.temperature(modelData.maximum))
                .arg(pane.system.weatherCondition(modelData.code))
        }
    }

    DrawerText {
        visualStyle: pane.visualStyle
        color: pane.visualStyle.muted
        visible: pane.weather.forecast.temperature !== undefined
        text: visible ? qsTr("Updated %1 · Open-Meteo").arg(pane.weather.updated.toLocaleString(Qt.locale(),
            Locale.ShortFormat)) : ""
    }

    FrameButton {
        width: Math.min(implicitWidth, pane.width)
        visualStyle: pane.visualStyle
        enabled: pane.weather.configured && !pane.weather.busy
        text: qsTr("Refresh")
        onClicked: pane.weather.refresh()
    }
}

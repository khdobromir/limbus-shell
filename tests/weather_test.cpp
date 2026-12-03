#include "weather.hpp"

#include <QDebug>

int main()
{
    const QByteArray valid = R"({
        "current": {"temperature_2m": 0, "weather_code": 45},
        "daily": {
            "time": ["2026-12-03", "2026-12-04"],
            "temperature_2m_min": [-5, -2],
            "temperature_2m_max": [4, 5],
            "weather_code": [45, 0]
        }
    })";
    const auto forecast = Weather::parseForecast(valid);
    if (!forecast.contains("temperature") || forecast.value("temperature").toDouble() != 0
        || forecast.value("code").toInt() != 45 || forecast.value("days").toList().size() != 2) {
        qCritical() << "Valid current and daily forecast rejected";
        return 1;
    }

    const auto extended = QByteArray(valid)
        .replace("2026-12-04", "2026-12-04\", \"2026-12-05\", \"2026-12-06\", \"2026-12-07")
        .replace("[-5, -2]", "[-5, -2, 1, 2, 3]")
        .replace("[4, 5]", "[4, 5, 6, 7, 8]")
        .replace("[45, 0]", "[45, 0, 0, 0, 0]");
    if (Weather::parseForecast(extended).value("days").toList().size() != 5) {
        qCritical() << "Extended daily forecast rejected";
        return 1;
    }

    for (const auto &invalid : {QByteArray("{}"), QByteArray(valid).replace("[45, 0]", "[45]"),
                               QByteArray(valid).replace("2026-12-03", "invalid"),
                               QByteArray(valid).replace("[-5, -2]", "[null, -2]"),
                               QByteArray(valid).replace("[4, 5]", "[-6, 5]")}) {
        if (!Weather::parseForecast(invalid).isEmpty()) {
            qCritical() << "Incomplete or inconsistent forecast accepted";
            return 1;
        }
    }
}

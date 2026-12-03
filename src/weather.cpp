#include "weather.hpp"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QUrlQuery>

#include <algorithm>
#include <cmath>

using namespace std::chrono_literals;

namespace {
constexpr auto refreshInterval = 45min;
constexpr qsizetype maxResponse = 64 * 1024;
constexpr int maxForecastDays = 7;
}

Weather::Weather(QObject *parent) : QObject(parent)
{
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, &Weather::request);
}

void Weather::configure(const QString &location, bool fahrenheit, int forecastDays)
{
    const auto parts = location.split(u',');
    bool validLatitude = false, validLongitude = false;
    const auto latitude = parts.value(0).toDouble(&validLatitude);
    const auto longitude = parts.value(1).toDouble(&validLongitude);
    const bool configured = parts.size() == 2 && validLatitude && validLongitude
        && std::abs(latitude) <= 90 && std::abs(longitude) <= 180;
    if (m_configured == configured && (!configured || (m_latitude == latitude && m_longitude == longitude
            && m_fahrenheit == fahrenheit && m_forecastDays == forecastDays)))
        return;

    m_timer.stop();
    if (m_reply) {
        disconnect(m_reply, nullptr, this, nullptr);
        m_reply->abort();
        m_reply->deleteLater();
        m_reply = nullptr;
    }
    m_configured = configured;
    m_latitude = latitude;
    m_longitude = longitude;
    m_fahrenheit = fahrenheit;
    m_forecastDays = std::clamp(forecastDays, 1, maxForecastDays);
    m_forecast.clear();
    m_updated = {};
    m_failed = m_busy = m_retried = false;
    emit forecastChanged();
    if (configured)
        request();
    else
        emit statusChanged();
}

void Weather::refresh()
{
    if (m_configured && !m_busy && QDateTime::currentMSecsSinceEpoch() >= m_manualRefreshAfter) {
        m_timer.stop();
        m_retried = false;
        request();
    }
}

void Weather::request()
{
    if (!m_network)
        m_network = new QNetworkAccessManager(this);

    QUrl url(QStringLiteral("https://api.open-meteo.com/v1/forecast"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("latitude"), QString::number(m_latitude, 'f', 4));
    query.addQueryItem(QStringLiteral("longitude"), QString::number(m_longitude, 'f', 4));
    query.addQueryItem(QStringLiteral("current"), QStringLiteral("temperature_2m,weather_code"));
    query.addQueryItem(QStringLiteral("daily"), QStringLiteral("temperature_2m_min,temperature_2m_max,weather_code"));
    query.addQueryItem(QStringLiteral("forecast_days"), QString::number(m_forecastDays));
    query.addQueryItem(QStringLiteral("timezone"), QStringLiteral("auto"));
    if (m_fahrenheit)
        query.addQueryItem(QStringLiteral("temperature_unit"), QStringLiteral("fahrenheit"));
    url.setQuery(query);

    QNetworkRequest request(url);
    request.setTransferTimeout(10s);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    auto *reply = m_reply = m_network->get(request);
    reply->setReadBufferSize(maxResponse + 1);
    m_busy = true;
    m_manualRefreshAfter = QDateTime::currentMSecsSinceEpoch() + 30000;
    emit statusChanged();

    QTimer::singleShot(10s, reply, [reply] {
        if (reply->isRunning())
            reply->abort();
    });
    connect(reply, &QNetworkReply::readyRead, this, [reply] {
        if (reply->bytesAvailable() > maxResponse)
            reply->abort();
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply] {
        const auto status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto forecast = reply->error() == QNetworkReply::NoError && status == 200
            && reply->bytesAvailable() <= maxResponse ? parseForecast(reply->readAll()) : QVariantMap();
        const bool retry = forecast.isEmpty() && !m_retried && (status == 0 || status >= 500);
        m_retried = retry;
        auto delay = std::chrono::seconds(retry ? 60 : refreshInterval / 1s);
        if (status == 429 || status == 503) {
            const auto retryAfter = reply->rawHeader("Retry-After").toLongLong();
            delay = std::max(delay, std::chrono::seconds(std::clamp<qint64>(retryAfter, 0, 86400)));
            m_manualRefreshAfter = QDateTime::currentMSecsSinceEpoch() + delay / 1ms;
        }

        m_reply = nullptr;
        m_busy = false;
        m_failed = forecast.isEmpty();
        reply->deleteLater();
        m_timer.start(delay);
        if (!forecast.isEmpty()) {
            m_forecast = forecast;
            m_updated = QDateTime::currentDateTimeUtc();
            emit forecastChanged();
        }
        emit statusChanged();
    });
}

QVariantMap Weather::parseForecast(const QByteArray &body)
{
    const auto document = QJsonDocument::fromJson(body);
    if (!document.isObject())
        return {};
    const auto response = document.object();
    const auto current = response.value("current").toObject();
    const auto temperature = current.value("temperature_2m");
    const auto code = current.value("weather_code");
    if (!temperature.isDouble() || code.toInt(-1) < 0)
        return {};

    const auto daily = response.value("daily").toObject();
    const auto dates = daily.value("time").toArray();
    const auto minima = daily.value("temperature_2m_min").toArray();
    const auto maxima = daily.value("temperature_2m_max").toArray();
    const auto codes = daily.value("weather_code").toArray();
    if (dates.isEmpty() || dates.size() > maxForecastDays || dates.size() != minima.size()
        || dates.size() != maxima.size() || dates.size() != codes.size())
        return {};

    QVariantList days;
    for (qsizetype i = 0; i < dates.size(); ++i) {
        const auto date = QDate::fromString(dates[i].toString(), Qt::ISODate);
        if (!date.isValid() || !minima[i].isDouble() || !maxima[i].isDouble()
            || minima[i].toDouble() > maxima[i].toDouble() || codes[i].toInt(-1) < 0)
            return {};
        days.append(QVariantMap{{"date", dates[i].toString()}, {"minimum", minima[i].toDouble()},
                                {"maximum", maxima[i].toDouble()}, {"code", codes[i].toInt()}});
    }
    return {{"temperature", temperature.toDouble()}, {"code", code.toInt()}, {"days", days}};
}

#pragma once

#include <QDateTime>
#include <QObject>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class QNetworkAccessManager;
class QNetworkReply;

class Weather : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantMap forecast READ forecast NOTIFY forecastChanged FINAL)
    Q_PROPERTY(QDateTime updated READ updated NOTIFY forecastChanged FINAL)
    Q_PROPERTY(bool configured READ configured NOTIFY statusChanged FINAL)
    Q_PROPERTY(bool busy READ busy NOTIFY statusChanged FINAL)
    Q_PROPERTY(bool failed READ failed NOTIFY statusChanged FINAL)

public:
    explicit Weather(QObject *parent = nullptr);

    QVariantMap forecast() const { return m_forecast; }
    QDateTime updated() const { return m_updated; }
    bool configured() const { return m_configured; }
    bool busy() const { return m_busy; }
    bool failed() const { return m_failed; }

    Q_INVOKABLE void configure(const QString &location, bool fahrenheit, int forecastDays);
    Q_INVOKABLE void refresh();

    static QVariantMap parseForecast(const QByteArray &body);

signals:
    void forecastChanged();
    void statusChanged();

private:
    void request();

    QNetworkAccessManager *m_network = nullptr;
    QNetworkReply *m_reply = nullptr;
    QTimer m_timer;
    QVariantMap m_forecast;
    QDateTime m_updated;
    qint64 m_manualRefreshAfter = 0;
    int m_forecastDays = 4;
    double m_latitude = 0;
    double m_longitude = 0;
    bool m_configured = false;
    bool m_fahrenheit = false;
    bool m_busy = false;
    bool m_failed = false;
    bool m_retried = false;
};

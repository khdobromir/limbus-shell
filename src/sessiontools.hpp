#pragma once

#include <QDateTime>
#include <QObject>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

class SessionTools : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QStringList powerActions READ powerActions NOTIFY powerActionsChanged FINAL)
    Q_PROPERTY(bool powerProfilesAvailable READ powerProfilesAvailable NOTIFY powerProfilesAvailableChanged FINAL)
    Q_PROPERTY(bool ownsNotifications READ ownsNotifications NOTIFY ownsNotificationsChanged FINAL)

public:
    explicit SessionTools(QObject *parent = nullptr);

    QStringList powerActions() const { return m_powerActions; }
    bool powerProfilesAvailable() const { return m_powerProfilesAvailable; }
    bool ownsNotifications() const { return m_ownsNotifications; }

    Q_INVOKABLE void watchNotifications();
    Q_INVOKABLE void checkPowerActions();
    Q_INVOKABLE void requestPowerAction(const QString &action);
    Q_INVOKABLE bool executableAvailable(const QString &name) const;
    Q_INVOKABLE QString worldTime(const QDateTime &date, const QString &zone, const QString &format) const;

signals:
    void powerActionsChanged();
    void powerProfilesAvailableChanged();
    void powerActionFailed(const QString &message);
    void ownsNotificationsChanged();

private:
    void checkPowerProfiles();
    void updateNotificationOwner(const QString &owner);

    QStringList m_powerActions;
    int m_pendingActions = 0;
    int m_profileCheck = 0;
    bool m_powerProfilesAvailable = false;
    bool m_watchingNotifications = false;
    bool m_sawNotificationOwnerChange = false;
    bool m_ownsNotifications = false;
};

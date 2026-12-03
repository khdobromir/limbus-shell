#include "sessiontools.hpp"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QLocale>
#include <QStandardPaths>
#include <QTimeZone>

namespace {
QDBusMessage logind(const QString &method)
{
    return QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.login1"),
        QStringLiteral("/org/freedesktop/login1"), QStringLiteral("org.freedesktop.login1.Manager"), method);
}

const QStringList powerMethods{QStringLiteral("Reboot"), QStringLiteral("PowerOff")};
const auto profilesService = QStringLiteral("net.hadess.PowerProfiles");
const auto notificationsService = QStringLiteral("org.freedesktop.Notifications");
}

SessionTools::SessionTools(QObject *parent) : QObject(parent)
{
    auto *watcher = new QDBusServiceWatcher(profilesService, QDBusConnection::systemBus(),
                                           QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this, &SessionTools::checkPowerProfiles);
    checkPowerProfiles();
}

void SessionTools::checkPowerProfiles()
{
    auto call = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("/org/freedesktop/DBus"), QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("NameHasOwner"));
    call << profilesService;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call, 3000), this);
    const auto check = ++m_profileCheck;
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, check, watcher] {
        const QDBusPendingReply<bool> reply = *watcher;
        watcher->deleteLater();
        if (check != m_profileCheck)
            return;
        const bool available = reply.isValid() && reply.value();
        if (available != m_powerProfilesAvailable) {
            m_powerProfilesAvailable = available;
            emit powerProfilesAvailableChanged();
        }
    });
}

void SessionTools::watchNotifications()
{
    if (m_watchingNotifications)
        return;
    m_watchingNotifications = true;

    const auto bus = QDBusConnection::sessionBus();
    auto *service = new QDBusServiceWatcher(notificationsService, bus,
        QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(service, &QDBusServiceWatcher::serviceOwnerChanged, this,
        [this](const QString &, const QString &, const QString &owner) {
            m_sawNotificationOwnerChange = true;
            updateNotificationOwner(owner);
        });

    auto call = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("/org/freedesktop/DBus"), QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("GetNameOwner"));
    call << notificationsService;
    auto *pending = new QDBusPendingCallWatcher(bus.asyncCall(call, 3000), this);
    connect(pending, &QDBusPendingCallWatcher::finished, this, [this, pending] {
        const QDBusPendingReply<QString> reply = *pending;
        pending->deleteLater();
        if (!m_sawNotificationOwnerChange && reply.isValid())
            updateNotificationOwner(reply.value());
    });
}

void SessionTools::updateNotificationOwner(const QString &owner)
{
    const bool owns = !owner.isEmpty() && owner == QDBusConnection::sessionBus().baseService();
    if (m_ownsNotifications != owns) {
        m_ownsNotifications = owns;
        emit ownsNotificationsChanged();
    }
}

void SessionTools::checkPowerActions()
{
    if (m_pendingActions != 0)
        return;
    m_pendingActions = static_cast<int>(powerMethods.size());
    m_powerActions.clear();
    emit powerActionsChanged();

    for (const auto &action : powerMethods) {
        auto call = logind(QStringLiteral("Can") + action);
        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call, 3000), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, action, watcher] {
            const QDBusPendingReply<QString> reply = *watcher;
            if (reply.isValid() && reply.value() == QStringLiteral("yes"))
                m_powerActions.append(action);
            watcher->deleteLater();
            if (--m_pendingActions == 0)
                emit powerActionsChanged();
        });
    }
}

void SessionTools::requestPowerAction(const QString &action)
{
    if (!m_powerActions.contains(action))
        return;
    auto call = logind(action);
    call << false;
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(call), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
        const QDBusPendingReply<> reply = *watcher;
        if (reply.isError())
            emit powerActionFailed(reply.error().message());
        watcher->deleteLater();
    });
}

bool SessionTools::executableAvailable(const QString &name) const
{
    return !name.isEmpty() && !QStandardPaths::findExecutable(name).isEmpty();
}

QString SessionTools::worldTime(const QDateTime &date, const QString &zone, const QString &format) const
{
    const QTimeZone timeZone(zone.toUtf8());
    if (!timeZone.isValid())
        return {};
    return QLocale().toString(date.toTimeZone(timeZone), format);
}

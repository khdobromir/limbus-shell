#include <gio/gdesktopappinfo.h>

#include "launchercatalog.hpp"

#include <QProcess>
#include <QtConcurrentRun>

#include <memory>

namespace {
bool commandMode(const QString &query)
{
    return query.trimmed().startsWith(u'>');
}

QStringList keywords(GDesktopAppInfo *entry)
{
    QStringList result;
    for (auto *word = g_desktop_app_info_get_keywords(entry); word && *word; ++word)
        result.append(QString::fromUtf8(*word));
    return result;
}

QString iconName(GAppInfo *app)
{
    auto *icon = g_app_info_get_icon(app);
    if (G_IS_THEMED_ICON(icon)) {
        const auto *names = g_themed_icon_get_names(G_THEMED_ICON(icon));
        return names ? QString::fromUtf8(names[0]) : QString();
    }
    if (G_IS_FILE_ICON(icon)) {
        auto *file = g_file_icon_get_file(G_FILE_ICON(icon));
        const std::unique_ptr<char, decltype(&g_free)> uri(g_file_get_uri(file), g_free);
        return QString::fromUtf8(uri.get());
    }
    return {};
}

void freeApplications(GList *applications)
{
    g_list_free_full(applications, g_object_unref);
}

QVariantList readApplications()
{
    const std::unique_ptr<GList, decltype(&freeApplications)> entries(g_app_info_get_all(), freeApplications);
    QVariantList result;
    for (auto *item = entries.get(); item; item = item->next) {
        auto *app = G_APP_INFO(item->data);
        if (!G_IS_DESKTOP_APP_INFO(app) || !g_app_info_should_show(app))
            continue;

        auto *entry = G_DESKTOP_APP_INFO(app);
        const auto id = QString::fromUtf8(g_app_info_get_id(app));
        const auto title = QString::fromUtf8(g_app_info_get_display_name(app));
        if (id.isEmpty() || title.isEmpty())
            continue;

        auto terms = keywords(entry);
        terms << QString::fromUtf8(g_app_info_get_executable(app))
              << QString::fromUtf8(g_app_info_get_description(app))
              << QString::fromUtf8(g_desktop_app_info_get_categories(entry));
        result.append(QVariantMap{{"id", id}, {"title", title}, {"icon", iconName(app)},
            {"detail", QString::fromUtf8(g_desktop_app_info_get_generic_name(entry))},
            {"terms", terms.join(u' ')}});
    }
    return result;
}
}

LauncherCatalog::LauncherCatalog(QObject *parent) : QObject(parent)
{
    connect(&m_catalogue, &QFutureWatcherBase::finished, this, [this] {
        m_applications = m_catalogue.result();
        m_loading = false;
        emit applicationsChanged();
        emit loadingChanged();
    });
    connect(&m_launch, &QFutureWatcherBase::finished, this, [this] {
        m_launchPending = false;
        emit launchFinished(m_request, m_launch.result());
    });
}

void LauncherCatalog::refresh()
{
    if (m_loading)
        return;
    m_loading = true;
    emit loadingChanged();
    m_catalogue.setFuture(QtConcurrent::run(readApplications));
}

bool LauncherCatalog::isCommand(const QString &query) const
{
    return commandMode(query);
}

QStringList LauncherCatalog::commandArguments(const QString &query)
{
    if (!commandMode(query) || query.size() > 4096 || query.contains(QChar::Null))
        return {};
    return QProcess::splitCommand(query.trimmed().sliced(1).trimmed());
}

int LauncherCatalog::startLaunch(QFuture<QString> future)
{
    m_launchPending = true;
    const auto request = ++m_request;
    m_launch.setFuture(future);
    return request;
}

int LauncherCatalog::launchCommand(const QString &query)
{
    const auto args = commandArguments(query);
    if (args.isEmpty() || m_launchPending)
        return 0;
    return startLaunch(QtConcurrent::run([args] {
        if (!QProcess::startDetached(args.front(), args.sliced(1)))
            return tr("Could not start %1. Check the executable and its permissions.").arg(args.front());
        return QString();
    }));
}

int LauncherCatalog::launchApplication(const QString &id)
{
    if (id.isEmpty() || m_launchPending)
        return 0;
    return startLaunch(QtConcurrent::run([id] {
        const std::unique_ptr<GDesktopAppInfo, decltype(&g_object_unref)> app(
            g_desktop_app_info_new(id.toUtf8().constData()), g_object_unref);
        if (!app || !g_app_info_should_show(G_APP_INFO(app.get())))
            return tr("This application is no longer available.");

        GError *launchError = nullptr;
        if (g_app_info_launch(G_APP_INFO(app.get()), nullptr, nullptr, &launchError))
            return QString();
        const std::unique_ptr<GError, decltype(&g_error_free)> error(launchError, g_error_free);
        return error ? QString::fromUtf8(error->message) : tr("Could not launch this application.");
    }));
}

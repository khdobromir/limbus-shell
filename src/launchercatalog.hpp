#pragma once

#include <QFutureWatcher>
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class LauncherCatalog : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList applications READ applications NOTIFY applicationsChanged FINAL)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged FINAL)

public:
    explicit LauncherCatalog(QObject *parent = nullptr);

    QVariantList applications() const { return m_applications; }
    bool loading() const { return m_loading; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE int launchApplication(const QString &id);
    Q_INVOKABLE int launchCommand(const QString &query);
    Q_INVOKABLE bool isCommand(const QString &query) const;

    static QStringList commandArguments(const QString &query);

signals:
    void applicationsChanged();
    void loadingChanged();
    void launchFinished(int request, const QString &error);

private:
    int startLaunch(QFuture<QString> future);

    QVariantList m_applications;
    QFutureWatcher<QVariantList> m_catalogue;
    QFutureWatcher<QString> m_launch;
    int m_request = 0;
    bool m_loading = false;
    bool m_launchPending = false;
};

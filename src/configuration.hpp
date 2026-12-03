#pragma once

#include <QFileSystemWatcher>
#include <QFutureWatcher>
#include <QJsonObject>
#include <QObject>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class Configuration : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantMap defaultBar READ defaultBar CONSTANT FINAL)
    Q_PROPERTY(QStringList widgets READ widgets CONSTANT FINAL)
    Q_PROPERTY(QString path READ path CONSTANT FINAL)
    Q_PROPERTY(bool ready READ ready NOTIFY statusChanged FINAL)
    Q_PROPERTY(bool busy READ busy NOTIFY statusChanged FINAL)
    Q_PROPERTY(int revision READ revision NOTIFY statusChanged FINAL)
    Q_PROPERTY(QString error READ error NOTIFY statusChanged FINAL)
    Q_PROPERTY(QString saveError READ saveError NOTIFY statusChanged FINAL)
    Q_PROPERTY(QVariantMap effective READ effective NOTIFY effectiveChanged FINAL)
    Q_PROPERTY(QVariantMap requested READ requested NOTIFY effectiveChanged FINAL)
    Q_PROPERTY(QVariantMap overrides READ overrides NOTIFY effectiveChanged FINAL)
    Q_PROPERTY(QStringList restartPending READ restartPending NOTIFY effectiveChanged FINAL)

public:
    explicit Configuration(QObject *parent = nullptr);

    QVariantMap defaultBar() const;
    QStringList widgets() const;
    QString path() const { return m_path; }
    bool ready() const { return m_ready; }
    bool busy() const { return m_busy; }
    int revision() const { return m_revision; }
    QString error() const { return m_error; }
    QString saveError() const { return m_saveError; }
    QVariantMap effective() const { return m_effective; }
    QVariantMap requested() const { return m_requested; }
    QVariantMap overrides() const { return m_overrides; }
    QStringList restartPending() const { return m_restartPending; }

    Q_INVOKABLE void reload();
    Q_INVOKABLE bool save(int revision, const QVariantMap &patch, bool reset = false);

signals:
    void statusChanged();
    void effectiveChanged();

private:
    struct Disk {
        QByteArray bytes;
        QString error;
        bool exists = false;
        bool operator==(const Disk &) const = default;
    };

    struct Result {
        Disk disk;
        QJsonObject values;
        QJsonObject overrides;
        QString error;
        QString saveError;
    };

    static Disk read(const QString &path);
    static Result load(const QString &path, Disk disk);
    bool watchPath();
    void complete();
    void start(QFuture<Result> operation);

    const QString m_path;
    const bool m_readOnly;
    Disk m_disk;
    QFileSystemWatcher m_watch;
    QTimer m_reload;
    QFutureWatcher<Result> m_operation;
    QVariantMap m_requested, m_overrides, m_effective;
    QStringList m_restartPending;
    QString m_error, m_saveError;
    int m_revision = 0;
    bool m_ready = false;
    bool m_busy = false;
    bool m_reloadPending = false;
};

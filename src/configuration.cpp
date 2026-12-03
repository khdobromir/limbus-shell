#include "configuration.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLockFile>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimeZone>
#include <QtConcurrentRun>

#include <cmath>
#include <utility>

namespace {
constexpr qsizetype maxFileSize = 128 * 1024;
const QJsonObject barDefaults{
    {"upper", QJsonArray{"clock", "weather", "media"}},
    {"middle", QJsonArray{"tray-item", "tray", "keyboard", "bluetooth", "brightness", "power"}},
    {"lower", QJsonArray{"notifications", "network", "audio", "battery"}},
    {"hidden", QJsonArray{}},
    {"workspaceSlots", 5},
    {"focusedWindow", true}
};
constexpr auto barGroups = {"upper", "middle", "lower"};
const QJsonArray widgetIds = [] {
    QJsonArray ids;
    for (const auto group : barGroups) {
        for (const auto widget : barDefaults.value(group).toArray())
            ids.append(widget);
    }
    return ids;
}();

struct Section {
    QString name;
    QJsonObject input;
    QJsonObject values;
    QJsonObject overrides;
    QStringList &errors;

    template<typename Check>
    void field(const char *key, QJsonValue fallback, Check valid, const char *env = nullptr)
    {
        const auto value = input.value(key);
        const bool validValue = !value.isUndefined() && valid(value);
        if (!value.isUndefined() && !validValue)
            errors.append(name + u'.' + key);
        values.insert(key, validValue ? value : fallback);

        if (!env || !qEnvironmentVariableIsSet(env))
            return;
        const QString raw = qEnvironmentVariable(env);
        QJsonValue override = raw;
        if (fallback.isDouble()) {
            bool ok = false;
            const double number = raw.toDouble(&ok);
            override = ok ? QJsonValue(number) : QJsonValue();
        } else if (fallback.isBool()) {
            override = raw == "0" || raw == "1" ? QJsonValue(raw == "1") : QJsonValue();
        } else if (fallback.isArray()) {
            QJsonArray parts;
            for (const auto &part : raw.split(u',')) {
                if (!part.trimmed().isEmpty())
                    parts.append(part.trimmed());
            }
            override = parts;
        }
        if (valid(override)) {
            values.insert(key, override);
            overrides.insert(key, QString::fromLatin1(env));
        } else {
            qWarning().noquote() << "Ignoring invalid configuration override" << env;
        }
    }

    void flag(const char *key, bool fallback, const char *env = nullptr)
    {
        field(key, fallback, [](const QJsonValue &value) { return value.isBool(); }, env);
    }

    void number(const char *key, double fallback, double min, double max, const char *env = nullptr,
                bool integer = true)
    {
        field(key, fallback, [=](const QJsonValue &value) {
            const double number = value.toDouble(NAN);
            return number >= min && number <= max && (!integer || std::trunc(number) == number);
        }, env);
    }

    void choice(const char *key, const char *fallback, const QJsonArray &choices, const char *env = nullptr)
    {
        field(key, fallback, [&](const QJsonValue &value) { return choices.contains(value); }, env);
    }

    void color(const char *key, const char *fallback, const char *env = nullptr)
    {
        field(key, fallback, [](const QJsonValue &value) {
            static const QRegularExpression hex("^#[a-fA-F0-9]{6}$");
            return value.isString() && (value.toString().isEmpty() || hex.match(value.toString()).hasMatch());
        }, env);
    }
};

struct Resolved {
    QJsonObject values;
    QJsonObject overrides;
    QStringList errors;
};

Resolved resolve(const QJsonObject &file)
{
    Resolved result;
    const auto section = [&](const char *name, auto fields) {
        const auto value = file.value(name);
        if (!value.isUndefined() && !value.isObject())
            result.errors.append(QString::fromLatin1(name));
        Section group{QString::fromLatin1(name), value.toObject(), {}, {}, result.errors};
        fields(group);
        result.values.insert(name, group.values);
        if (!group.overrides.isEmpty())
            result.overrides.insert(name, group.overrides);
    };

    const bool replacing = qEnvironmentVariable("LIMBUS_REPLACING") == "1";
    section("appearance", [&](Section &s) {
        s.choice("theme", replacing ? "omarchy" : "standalone", {"standalone", "omarchy", "custom"}, "LIMBUS_THEME");
        s.choice("material", "solid", {"solid", "glass"}, "LIMBUS_MATERIAL");
        s.number("glassOpacity", 0.85, 0.1, 1, "LIMBUS_GLASS_OPACITY", false);
        s.number("outlineOpacity", 0.15, 0, 1, "LIMBUS_GLASS_OUTLINE_OPACITY", false);
        s.color("background", "", "LIMBUS_BACKGROUND");
        s.color("foreground", "", "LIMBUS_FOREGROUND");
        s.color("accent", "", "LIMBUS_ACCENT");
        s.color("muted", "", "LIMBUS_MUTED");
        s.color("border", "", "LIMBUS_BORDER");
        s.color("urgent", "");
        s.field("fontFamily", "", [](const QJsonValue &v) { return v.isString() && v.toString().size() <= 128; });
        s.field("textSize", 0, [](const QJsonValue &v) {
            const double n = v.toDouble(NAN);
            return n == 0 || (n >= 9 && n <= 24 && std::trunc(n) == n);
        });
        s.number("controlRadius", 6, 0, 24);
    });
    section("frame", [](Section &s) {
        s.number("primaryWidth", 40, 26, 96, "LIMBUS_PRIMARY_WIDTH");
        s.number("edgeThickness", 15, 4, 48, "LIMBUS_THICKNESS");
        s.number("radius", 16, 0, 64, "LIMBUS_RADIUS");
        s.number("drawerDepth", 280, 180, 640, "LIMBUS_DRAWER_DEPTH");
        s.number("drawerLength", 360, 180, 900, "LIMBUS_DRAWER_LENGTH");
    });
    section("motion", [](Section &s) {
        s.flag("enabled", true, "LIMBUS_ANIMATIONS");
        s.number("expandMs", 220, 0, 2000, "LIMBUS_EXPAND_MS");
        s.number("collapseMs", 180, 0, 2000, "LIMBUS_COLLAPSE_MS");
        s.number("hoverMs", 100, 0, 2000, "LIMBUS_HOVER_MS");
        s.number("leaveMs", 200, 0, 2000, "LIMBUS_LEAVE_MS");
    });
    section("bar", [&](Section &s) {
        const auto widgetList = [](const QJsonValue &value) {
            QJsonArray seen;
            for (const auto widget : value.toArray()) {
                if (!widgetIds.contains(widget) || seen.contains(widget))
                    return false;
                seen.append(widget);
            }
            return value.isArray();
        };
        for (const auto group : barGroups)
            s.field(group, barDefaults.value(group), widgetList);
        s.field("hidden", barDefaults.value("hidden"), widgetList);
        s.number("workspaceSlots", barDefaults.value("workspaceSlots").toInt(), 1, 8);
        s.flag("focusedWindow", barDefaults.value("focusedWindow").toBool());

        // Explicit groups move widgets out of omitted groups. Unlisted widgets retain their default group.
        QJsonArray assigned;
        for (const auto group : barGroups) {
            if (!s.input.contains(group))
                continue;
            for (const auto widget : s.values.value(group).toArray()) {
                if (assigned.contains(widget))
                    result.errors.append(QStringLiteral("bar.%1 (duplicate widget)").arg(QLatin1StringView(group)));
                assigned.append(widget);
            }
        }
        for (const auto group : barGroups) {
            if (s.input.contains(group))
                continue;
            QJsonArray remaining;
            for (const auto widget : s.values.value(group).toArray()) {
                if (!assigned.contains(widget))
                    remaining.append(widget);
            }
            s.values.insert(group, remaining);
        }
    });
    section("clock", [](Section &s) {
        s.choice("format", "locale", {"locale", "12", "24"}, "LIMBUS_CLOCK_FORMAT");
        s.field("zones", QJsonArray{}, [](const QJsonValue &v) {
            if (!v.isArray() || v.toArray().size() > 8)
                return false;
            for (const auto zone : v.toArray()) {
                if (!QTimeZone::isTimeZoneIdAvailable(zone.toString().toUtf8()))
                    return false;
            }
            return true;
        }, "LIMBUS_TIME_ZONES");
        s.choice("firstDay", "locale", {"locale", "monday", "sunday"});
    });
    section("weather", [](Section &s) {
        s.field("location", "", [](const QJsonValue &v) {
            if (!v.isString() || v.toString().size() > 64)
                return false;
            if (v.toString().isEmpty())
                return true;
            const auto parts = v.toString().split(u',');
            if (parts.size() != 2)
                return false;
            bool latOk = false, lonOk = false;
            const double lat = parts[0].toDouble(&latOk), lon = parts[1].toDouble(&lonOk);
            return latOk && lonOk && std::abs(lat) <= 90 && std::abs(lon) <= 180;
        }, "LIMBUS_WEATHER_LOCATION");
        s.flag("enabled", !s.values.value("location").toString().isEmpty());
        s.choice("unit", "C", {"C", "F"}, "LIMBUS_WEATHER_UNIT");
        s.number("forecastDays", 4, 1, 7);
    });
    section("media", [](Section &s) {
        s.flag("indicator", true);
        s.choice("selection", "playing", {"playing", "stable"});
    });
    section("notifications", [&](Section &s) {
        s.flag("server", replacing, "LIMBUS_NOTIFICATIONS");
        s.flag("dnd", false);
        s.flag("banners", true);
        s.flag("criticalBypassDnd", false);
        s.number("historyLimit", 48, 1, 48);
        s.number("bannerMs", 5000, 500, 30000);
    });
    section("osd", [](Section &s) {
        s.flag("enabled", true);
        s.flag("volume", true);
        s.flag("mute", true);
        s.flag("microphone", true);
        s.flag("brightness", true);
        s.number("durationMs", 1500, 250, 10000, "LIMBUS_OSD_MS");
    });
    section("runtime", [&](Section &s) {
        s.flag("tray", replacing, "LIMBUS_TRAY");
        s.flag("brightnessPoll", false, "LIMBUS_BRIGHTNESS_POLL");
    });
    return result;
}

QJsonObject parse(const QByteArray &bytes, QString &error)
{
    QJsonParseError parseError;
    const auto document = QJsonDocument::fromJson(bytes, &parseError);
    if (parseError.error != QJsonParseError::NoError)
        error = QObject::tr("Invalid JSON at byte %1 (%2).").arg(parseError.offset).arg(parseError.errorString());
    else if (!document.isObject())
        error = QObject::tr("The configuration must be a JSON object.");
    return document.object();
}

QJsonObject merge(QJsonObject file, const QJsonObject &patch, bool reset)
{
    if (reset) {
        const auto known = resolve({}).values;
        for (auto section = known.constBegin(); section != known.constEnd(); ++section) {
            auto group = file.value(section.key()).toObject();
            for (const auto &field : section.value().toObject().keys())
                group.remove(field);
            if (group.isEmpty())
                file.remove(section.key());
            else
                file.insert(section.key(), group);
        }
    }
    for (auto section = patch.constBegin(); section != patch.constEnd(); ++section) {
        auto group = file.value(section.key()).toObject();
        const auto edits = section.value().toObject();
        for (auto field = edits.constBegin(); field != edits.constEnd(); ++field)
            group.insert(field.key(), field.value());
        file.insert(section.key(), group);
    }
    return file;
}
}

Configuration::Configuration(QObject *parent)
    : QObject(parent),
      m_path(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/limbus/config.json"),
      m_readOnly(qEnvironmentVariable("LIMBUS_PREFLIGHT") == "1")
{
    m_reload.setSingleShot(true);
    m_reload.setInterval(70);
    connect(&m_watch, &QFileSystemWatcher::fileChanged, &m_reload, qOverload<>(&QTimer::start));
    connect(&m_watch, &QFileSystemWatcher::directoryChanged, &m_reload, qOverload<>(&QTimer::start));
    connect(&m_reload, &QTimer::timeout, this, &Configuration::reload);
    connect(&m_operation, &QFutureWatcher<Result>::finished, this, &Configuration::complete);
    QTimer::singleShot(0, this, &Configuration::reload);
}

QVariantMap Configuration::defaultBar() const
{
    return barDefaults.toVariantMap();
}

QStringList Configuration::widgets() const
{
    QStringList names;
    for (const auto widget : widgetIds)
        names.append(widget.toString());
    return names;
}

Configuration::Disk Configuration::read(const QString &path)
{
    QFile file(path);
    const QFileInfo info(path);
    if (!info.exists() && !info.isSymLink()) {
        // QFileInfo::exists also returns false through an inaccessible parent.
        for (auto directory = info.absolutePath();; directory = QFileInfo(directory).absolutePath()) {
            const QFileInfo parent(directory);
            if (parent.exists()) {
                if (!parent.isDir() || !parent.isExecutable())
                    return {{}, tr("Cannot access the configuration directory."), true};
                break;
            }
            if (directory == QDir::rootPath())
                break;
        }
        return {};
    }
    if (!info.isFile())
        return {{}, tr("%1 is not a readable regular file.").arg(path), true};
    if (!file.open(QIODevice::ReadOnly))
        return {{}, tr("Cannot read %1 (%2).").arg(path, file.errorString()), true};
    auto bytes = file.read(maxFileSize + 1);
    if (file.error() != QFileDevice::NoError)
        return {{}, tr("Cannot read %1 (%2).").arg(path, file.errorString()), true};
    if (bytes.size() > maxFileSize)
        return {bytes, tr("The configuration exceeds 128 KiB."), true};
    return {bytes, {}, true};
}

Configuration::Result Configuration::load(const QString &path, Disk disk)
{
    auto error = disk.error;
    const auto file = disk.exists && error.isEmpty() ? parse(disk.bytes, error) : QJsonObject{};
    auto resolved = resolve(file);
    if (error.isEmpty() && !resolved.errors.isEmpty())
        error = tr("Invalid configuration values: %1.").arg(resolved.errors.join(", "));
    if (!error.isEmpty()) {
        qWarning().noquote() << path << error;
        resolved = resolve({});
    }
    return {std::move(disk), std::move(resolved.values), std::move(resolved.overrides), error, {}};
}

bool Configuration::watchPath()
{
    QStringList paths;
    const QFileInfo file(m_path);
    for (auto directory = file.absolutePath();; directory = QFileInfo(directory).absolutePath()) {
        if (QFileInfo(directory).isDir())
            paths.append(directory);
        if (directory == QDir::rootPath())
            break;
    }
    if (file.isFile())
        paths.append(m_path);
    const auto watched = m_watch.files() + m_watch.directories();
    bool added = false;
    for (const auto &path : watched) {
        if (!paths.contains(path))
            m_watch.removePath(path);
    }
    for (const auto &path : paths) {
        if (!watched.contains(path) && m_watch.addPath(path))
            added = true;
    }
    return added;
}

void Configuration::start(QFuture<Result> operation)
{
    m_busy = true;
    m_operation.setFuture(operation);
    emit statusChanged();
}

void Configuration::reload()
{
    if (m_busy) {
        m_reloadPending = true;
        return;
    }
    // A renamed directory can remain registered under its old path while its inode survives.
    const auto watched = m_watch.files() + m_watch.directories();
    if (!watched.isEmpty())
        m_watch.removePaths(watched);
    watchPath();
    start(QtConcurrent::run([path = m_path] { return load(path, read(path)); }));
}

bool Configuration::save(int revision, const QVariantMap &patch, bool reset)
{
    if (m_readOnly || !m_ready || m_busy)
        return false;
    if (revision != m_revision) {
        m_saveError = tr("The file changed on disk. Reload your edits before applying.");
        emit statusChanged();
        return false;
    }

    m_saveError.clear();
    start(QtConcurrent::run([path = m_path, expected = m_disk, edits = QJsonObject::fromVariantMap(patch), reset] {
        auto current = read(path);
        const auto finish = [&](const QString &message) {
            auto result = load(path, current);
            result.saveError = message;
            return result;
        };
        const auto conflict = tr("The file changed on disk. Reload your edits before applying.");
        if (current != expected)
            return finish(conflict);
        if (!current.error.isEmpty())
            return finish(current.error);

        QString parseError;
        const auto file = current.exists ? parse(current.bytes, parseError) : QJsonObject{};
        if (!reset && !parseError.isEmpty())
            return finish(parseError);
        const auto updated = merge(file, edits, reset);
        const auto bytes = QJsonDocument(updated).toJson();
        auto result = load(path, {bytes, {}, true});
        if (!result.error.isEmpty())
            return finish(result.error);
        if (bytes.size() > maxFileSize)
            return finish(tr("The configuration exceeds 128 KiB."));

        const auto directory = QFileInfo(path).absolutePath();
        if (!QDir().mkpath(directory))
            return finish(tr("Cannot create %1.").arg(directory));
        QLockFile lock(path + ".lock");
        if (!lock.tryLock())
            return finish(tr("Cannot lock the configuration for writing."));
        current = read(path);
        if (current != expected)
            return finish(conflict);

        QSaveFile output(path);
        if (!output.open(QIODevice::WriteOnly) || output.write(bytes) != bytes.size())
            return finish(tr("Cannot write %1 (%2).").arg(path, output.errorString()));
        current = read(path);
        if (current != expected)
            return finish(conflict);
        if (!output.commit())
            return finish(tr("Cannot replace %1 (%2).").arg(path, output.errorString()));
        return result;
    }));
    return true;
}

void Configuration::complete()
{
    const auto result = m_operation.result();
    const bool changed = !m_ready || m_disk != result.disk;
    if (changed) {
        m_disk = result.disk;
        ++m_revision;
    }
    m_error = result.error;
    if (!result.saveError.isEmpty() || changed || !m_ready)
        m_saveError = result.saveError;
    if (!m_ready || m_error.isEmpty()) {
        const auto requested = result.values.toVariantMap();
        const auto overrides = result.overrides.toVariantMap();
        auto effective = requested;
        QStringList restart;
        if (m_ready) {
            for (const auto &[group, field] : {std::pair{"appearance", "material"}, {"notifications", "server"},
                                               {"runtime", "tray"}}) {
                auto values = effective.value(group).toMap();
                const auto started = m_effective.value(group).toMap().value(field);
                if (values.value(field) != started)
                    restart.append(QString::fromLatin1(group) + u'.' + field);
                values.insert(field, started);
                effective.insert(group, values);
            }
        }
        if (m_requested != requested || m_effective != effective || m_overrides != overrides) {
            m_requested = requested;
            m_effective = effective;
            m_overrides = overrides;
            m_restartPending = restart;
            emit effectiveChanged();
        }
    }
    m_ready = true;
    m_busy = false;
    const bool newWatches = watchPath();
    emit statusChanged();
    if (std::exchange(m_reloadPending, false) || newWatches)
        m_reload.start();
}

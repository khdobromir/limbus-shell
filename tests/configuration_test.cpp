#include "configuration.hpp"

#include <QCoreApplication>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcessEnvironment>
#include <QSaveFile>
#include <QTemporaryDir>
#include <QTimer>

#include <cstdio>
#include <cstdlib>
#include <functional>
#include <source_location>

namespace {
void require(bool condition, const char *message, std::source_location where = std::source_location::current())
{
    if (!condition) {
        std::fprintf(stderr, "Line %u: %s\n", where.line(), message);
        std::exit(1);
    }
}

void await(Configuration &config, const std::function<bool()> &condition,
           std::source_location where = std::source_location::current())
{
    if (condition())
        return;
    QEventLoop loop;
    QTimer::singleShot(3000, &loop, &QEventLoop::quit);
    QObject::connect(&config, &Configuration::statusChanged, &loop, [&] {
        if (condition())
            loop.quit();
    });
    loop.exec();
    require(condition(), "Timed out waiting for a configuration change", where);
}

void replace(const QString &path, const QByteArray &contents)
{
    QSaveFile file(path);
    require(file.open(QIODevice::WriteOnly) && file.write(contents) == contents.size() && file.commit(),
            "Could not atomically replace fixture configuration");
}

QVariant get(const QVariantMap &values, const char *group, const char *key)
{
    return values.value(group).toMap().value(key);
}
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QTemporaryDir directory;
    require(directory.isValid(), "Could not create fixture directory");
    const auto variables = QProcessEnvironment::systemEnvironment().keys();
    for (const auto &name : variables) {
        if (name.startsWith("LIMBUS_"))
            qunsetenv(name.toLatin1().constData());
    }
    const auto configHome = directory.filePath("config");
    qputenv("XDG_CONFIG_HOME", QFile::encodeName(configHome));
    qputenv("LIMBUS_THEME", "custom");
    Configuration config;
    await(config, [&] { return config.ready(); });
    const auto path = config.path();
    require(path == configHome + "/limbus/config.json" && !QFileInfo::exists(configHome),
            "Default load initialized the configuration directory");
    require(get(config.effective(), "frame", "primaryWidth").toInt() == 40
                && get(config.effective(), "appearance", "theme").toString() == "custom",
            "Wrong defaults or environment precedence");

    require(QDir().mkpath(QFileInfo(path).absolutePath()), "Could not create fixture configuration directory");
    const QByteArray partial = R"({"appearance":{"theme":"standalone","material":"glass"},
         "frame":{"primaryWidth":56}, "future":{"option":"keep"}})";
    replace(path, partial);
    await(config, [&] { return get(config.effective(), "frame", "primaryWidth").toInt() == 56 && !config.busy(); });
    require(get(config.effective(), "appearance", "theme").toString() == "custom"
                && get(config.overrides(), "appearance", "theme").toString() == "LIMBUS_THEME"
                && get(config.effective(), "appearance", "material").toString() == "solid"
                && config.restartPending().contains("appearance.material"),
            "A launch override or startup-only value changed on reload");

    for (const auto &invalid : {QByteArray("{"), QByteArray(R"({"frame":{"primaryWidth":false}})"),
                                QByteArray(R"({"frame":{"primaryWidth":150}})"),
                                QByteArray(R"({"bar":{"upper":["audio"],"middle":["audio"]}})"),
                                QByteArray(R"({"bar":{"upper":["imaginary"]}})"),
                                QByteArray(R"({"clock":{"zones":["Bogus/Zone"]}})"),
                                QByteArray(R"({"appearance":{"material":"ice"}})")}) {
        const int revision = config.revision();
        replace(path, invalid);
        await(config, [&] { return config.revision() != revision && !config.busy(); });
        require(!config.error().isEmpty() && get(config.effective(), "frame", "primaryWidth").toInt() == 56,
                "Invalid external edit displaced the last valid configuration");
    }

    require(QDir(configHome).rename("limbus", "old"), "Could not move fixture directory");
    require(QDir().mkpath(QFileInfo(path).absolutePath()), "Could not replace fixture directory");
    replace(path, partial);
    await(config, [&] { return config.error().isEmpty() && !config.busy(); });

    const QVariantMap patch{{"frame", QVariantMap{{"primaryWidth", 63}}}};
    require(config.save(config.revision(), patch), "Could not start save");
    await(config, [&] { return !config.busy(); });
    QFile file(path);
    require(file.open(QIODevice::ReadOnly), "Could not read saved file");
    const auto saved = QJsonDocument::fromJson(file.readAll()).object();
    file.close();
    require(config.saveError().isEmpty() && get(config.effective(), "frame", "primaryWidth").toInt() == 63
                && saved.value("future").toObject().value("option").toString() == "keep"
                && saved.value("appearance").toObject().value("theme").toString() == "standalone",
            "Save lost unknown keys or persisted environment values");

    const int oldRevision = config.revision();
    replace(path, partial);
    require(config.save(oldRevision, patch), "Could not start conflict check");
    await(config, [&] { return !config.busy(); });
    require(!config.saveError().isEmpty() && get(config.effective(), "frame", "primaryWidth").toInt() == 56,
            "A save overwrote an unseen external edit");

    replace(path, "{");
    await(config, [&] { return !config.error().isEmpty() && !config.busy(); });
    require(config.save(config.revision(), {}, true), "Could not start recovery");
    await(config, [&] { return !config.busy(); });
    require(config.saveError().isEmpty() && config.error().isEmpty()
                && get(config.effective(), "frame", "primaryWidth").toInt() == 40,
            "Reset did not recover from malformed JSON");

    qunsetenv("LIMBUS_THEME");
    qputenv("LIMBUS_REPLACING", "1");
    Configuration replacement;
    await(replacement, [&] { return replacement.ready(); });
    require(get(replacement.effective(), "appearance", "theme").toString() == "omarchy"
                && get(replacement.effective(), "runtime", "tray").toBool(),
            "Replacement did not default to Omarchy and tray hosting");
    const int revision = replacement.revision();
    replace(path, partial);
    await(replacement, [&] { return replacement.revision() != revision && !replacement.busy(); });
    require(get(replacement.effective(), "appearance", "theme").toString() == "standalone",
            "Replacement overrode an explicit file theme");

    replace(path, "{");
    Configuration invalidStartup;
    await(invalidStartup, [&] { return invalidStartup.ready(); });
    require(!invalidStartup.error().isEmpty()
                && get(invalidStartup.effective(), "frame", "primaryWidth").toInt() == 40,
            "An initially malformed file did not fall back to defaults");
}

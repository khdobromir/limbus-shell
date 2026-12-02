#include "launchercatalog.hpp"

#include <QCoreApplication>
#include <QDebug>
#include <QQmlComponent>
#include <QQmlEngine>

#include <memory>

int main(int argc, char **argv)
{
    const QCoreApplication app(argc, argv);
    if (argc != 2)
        return 1;

    if (!LauncherCatalog::commandArguments("touch filename").isEmpty()
        || !LauncherCatalog::commandArguments(" > ").isEmpty()
        || LauncherCatalog::commandArguments(" > program \"a b\" | other ")
            != QStringList{"program", "a b", "|", "other"}) {
        qCritical() << "Command mode must be explicit and preserve literal arguments";
        return 1;
    }

    QQmlEngine engine;
    QQmlComponent component(&engine);
    component.setData(R"(
        import QtQml
        import "../qml/LauncherSearch.js" as Search

        QtObject {
            readonly property var candidates: [
                { id: "app", name: "editor", title: "Editor", terms: "text development" },
                { id: "window", name: "draft", title: "Draft", terms: "editor notes workspace 2" }
            ]
            readonly property bool exactFirst: Search.rank(candidates, "Editor", 1)[0].id === "app"
            readonly property bool multiWord: Search.rank(candidates, "editor workspace 2", 40)[0].id === "window"
            readonly property bool emptyResults: Search.rank(candidates, "other", 40).length === 0
        }
    )", QUrl::fromLocalFile(QString::fromLocal8Bit(argv[1]) + "/LauncherChecks.qml"));
    const std::unique_ptr<QObject> results(component.create());
    if (!results) {
        qCritical().noquote() << component.errorString();
        return 1;
    }
    for (const char *name : {"exactFirst", "multiWord", "emptyResults"}) {
        if (!results->property(name).toBool()) {
            qCritical() << "Launcher ranking check failed:" << name;
            return 1;
        }
    }
}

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

    QQmlEngine engine;
    engine.addImportPath(QString::fromLocal8Bit(argv[1]));
    QQmlComponent component(&engine);
    component.setData(R"(
        import QtQml
        import Limbus.Core

        QtObject {
            readonly property frameLayout normal: FrameGeometry.layout(Qt.size(1440, 810), 24, 20, 280, 360)
            readonly property frameLayout small: FrameGeometry.layout(Qt.size(39, 27), 24, 20, 280, 360)
            readonly property frameLayout narrow: FrameGeometry.layout(Qt.size(60, 120), 24, 20, 280, 360)
            readonly property frameLayout invalid: FrameGeometry.layout(Qt.size(0, 0), -1, -2, -3, -4)

            readonly property bool defaults: normal.thickness === 24 && normal.radius === 20
                && normal.drawerDepth === 280 && normal.drawerTop === 225
                && normal.drawerLength === 360 && normal.shoulder === 90
            readonly property bool smallOpening: small.thickness === 13 && small.radius === 0
                && small.drawerDepth === 13 && small.drawerLength === 0
            readonly property bool narrowOpening: narrow.radius === 6 && narrow.drawerDepth === 30
                && narrow.drawerTop === 30 && narrow.drawerLength === 60
            readonly property bool emptyOutput: invalid.thickness === 0 && invalid.radius === 0
                && invalid.drawerDepth === 0 && invalid.drawerLength === 0
        }
    )", QUrl(QStringLiteral("qrc:/geometry/Checks.qml")));

    const std::unique_ptr<QObject> checks(component.create());
    if (!checks) {
        qCritical().noquote() << component.errorString();
        return 1;
    }

    bool passed = true;
    for (const char *check : {"defaults", "smallOpening", "narrowOpening", "emptyOutput"}) {
        if (!checks->property(check).toBool()) {
            qCritical() << "Frame geometry check failed:" << check;
            passed = false;
        }
    }
    return passed ? 0 : 1;
}

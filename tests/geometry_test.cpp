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
            readonly property frameLayout normal: FrameGeometry.layout(Qt.size(1440, 810), 15, 16, 280, 360)
            readonly property frameLayout portrait: FrameGeometry.layout(Qt.size(300, 900), 15, 16, 280, 360)
            readonly property frameLayout small: FrameGeometry.layout(Qt.size(39, 27), 24, 20, 280, 360)
            readonly property frameLayout invalid: FrameGeometry.layout(Qt.size(0, 0), -1, -2, -3, -4)

            readonly property bool defaults: normal.thickness === 15 && normal.radius === 16
                && normal.drawerBounds(FrameGeometry.Left, 0) === Qt.rect(0, 345, 15, 120)
            readonly property bool orientations:
                normal.drawerBounds(FrameGeometry.Top, 1) === Qt.rect(540, 0, 360, 280)
                && normal.drawerBounds(FrameGeometry.Right, 1) === Qt.rect(1160, 225, 280, 360)
                && normal.drawerBounds(FrameGeometry.Bottom, 1) === Qt.rect(540, 530, 360, 280)
                && normal.drawerBounds(FrameGeometry.Left, 1) === Qt.rect(0, 225, 280, 360)
            readonly property bool shoulderMask:
                covers(FrameGeometry.Left, 1, 34, 270)
                && covers(FrameGeometry.Left, 0.5, 34, 270)
                && !covers(FrameGeometry.Left, 0, 34, 270)
                && !covers(FrameGeometry.Left, 1, 280, 270)
                && !covers(FrameGeometry.Left, 1, 720, 405)
            readonly property bool smallOpening: small.thickness === 13 && small.radius === 0
                && small.drawerBounds(FrameGeometry.Left, 1).height === 0
            readonly property bool portraitOpening:
                portrait.drawerBounds(FrameGeometry.Left, 1) === Qt.rect(0, 270, 269, 360)
                && portrait.drawerBounds(FrameGeometry.Top, 1) === Qt.rect(31, 0, 238, 280)
            readonly property bool emptyOutput: invalid.thickness === 0 && invalid.radius === 0
                && invalid.contour(FrameGeometry.Left, 1) === ""

            function covers(edge: int, reveal: real, x: int, y: int): bool {
                for (const rect of normal.inputRects(edge, reveal)) {
                    if (x >= rect.x && x < rect.x + rect.width
                        && y >= rect.y && y < rect.y + rect.height)
                        return true;
                }
                return false;
            }
        }
    )", QUrl(QStringLiteral("qrc:/geometry/Checks.qml")));

    const std::unique_ptr<QObject> checks(component.create());
    if (!checks) {
        qCritical().noquote() << component.errorString();
        return 1;
    }

    bool passed = true;
    for (const char *check : {"defaults", "orientations", "shoulderMask",
                              "smallOpening", "portraitOpening", "emptyOutput"}) {
        if (!checks->property(check).toBool()) {
            qCritical() << "Frame geometry check failed:" << check;
            passed = false;
        }
    }
    return passed ? 0 : 1;
}

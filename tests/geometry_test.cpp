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
            readonly property list<frameSection> sections: [
                { edge: FrameGeometry.Top, length: 360, depth: 280 },
                { edge: FrameGeometry.Right, length: 360, depth: 280 },
                { edge: FrameGeometry.Bottom, length: 360, depth: 280 },
                { edge: FrameGeometry.Left, length: 360, depth: 280, activationLength: 80 }
            ]
            readonly property frameLayout normal: FrameGeometry.layout(Qt.size(1440, 810), 15, 16, sections)
            readonly property frameLayout portrait: FrameGeometry.layout(Qt.size(300, 900), 15, 16, sections)
            readonly property frameLayout small: FrameGeometry.layout(Qt.size(39, 27), 24, 20, sections)
            readonly property frameLayout invalid: FrameGeometry.layout(Qt.size(0, 0), -1, -2, sections)

            readonly property list<frameSection> crowdedSections: [
                { edge: FrameGeometry.Top, position: 0.65, length: 600, depth: 900 },
                { edge: FrameGeometry.Top, position: 0.35, length: 600, depth: 900 },
                { edge: FrameGeometry.Left, position: 0.2, length: 600, depth: 900 },
                { edge: FrameGeometry.Bottom, position: 0.35, length: 600, depth: 900 }
            ]
            readonly property frameLayout crowded: FrameGeometry.layout(Qt.size(800, 600), 15, 16, crowdedSections)
            readonly property frameLayout workspace: FrameGeometry.layout(Qt.size(1024, 768), 15, 16, [
                { edge: FrameGeometry.Top, position: 0.34, length: 348, depth: 280,
                    shoulderFraction: 1 / 6, activationLength: 210 },
                { edge: FrameGeometry.Top, position: 0.65, length: 360, depth: 280 }
            ])

            readonly property bool defaults: normal.thickness === 15 && normal.radius === 16
                && normal.activationBounds(3) === Qt.rect(0, 365, 15, 80)
            readonly property bool orientations:
                normal.contentBounds(0, 1) === Qt.rect(660, 0, 120, 280)
                && normal.contentBounds(1, 1) === Qt.rect(1215, 345, 225, 120)
                && normal.contentBounds(2, 1) === Qt.rect(660, 530, 120, 280)
                && normal.contentBounds(3, 1) === Qt.rect(0, 345, 225, 120)
                && normal.contentBounds(3, 0.5).width === 120
            readonly property bool shoulderMask:
                hit(normal, [1, 0, 0, 1], 34, 270) === 3
                && hit(normal, [0.6, 0, 0, 0.5], 34, 270) === 3
                && hit(normal, [0.6, 0, 0, 0.5], 720, 100) === 0
                && hit(normal, [0.6, 0, 0, 0], 34, 270) === -1
                && hit(normal, [1, 0, 0, 1], 225, 270) === -1
                && hit(normal, [1, 0, 0, 1], 720, 405) === -1
                && hit(normal, [0, 0, 0, 0], 5, 404) === 3
            readonly property bool simultaneous:
                disjointMasks()
                && hit(crowded, [0.5, 0.5, 1, 1], 520, 20) === 0
                && hit(crowded, [0.5, 0.5, 1, 1], 270, 20) === 1
                && crowded.contour([0.5, 0.5, 1, 1]).split("C").length === 25
            readonly property bool smallOpening: small.thickness === 13 && small.radius === 0
                && small.activationBounds(3).height === 0
            readonly property bool portraitOpening:
                portrait.contentBounds(3, 1) === Qt.rect(0, 390, 149, 120)
                && portrait.contentBounds(0, 1) === Qt.rect(110, 0, 80, 31)
            readonly property bool emptyOutput: invalid.thickness === 0 && invalid.radius === 0
                && invalid.contour([1, 1, 1, 1]) === ""
            readonly property bool workspaceDrawer: workspace.thickness === 15
                && workspace.activationBounds(0) === Qt.rect(228, 0, 210, 15)
                && workspace.contentBounds(0, 1) === Qt.rect(217, 0, 232, 159)
                && hit(workspace, [1, 1], 230, 150) === 0
                && hit(workspace, [1, 1], 159, 150) === -1

            function hit(layout: frameLayout, progress: list<real>, x: real, y: real): int {
                return layout.sectionAt(Qt.point(x, y), layout.inputRects(progress));
            }

            function disjointMasks(): bool {
                const mask = crowded.inputRects([1, 1, 1, 1]);
                const stride = mask.length / crowdedSections.length;
                for (let a = 0; a < mask.length; ++a) {
                    const r = mask[a];
                    for (let b = (Math.floor(a / stride) + 1) * stride; b < mask.length; ++b) {
                        const s = mask[b];
                        if (Math.max(r.x, s.x) < Math.min(r.x + r.width, s.x + s.width)
                            && Math.max(r.y, s.y) < Math.min(r.y + r.height, s.y + s.height))
                            return false;
                    }
                }
                return true;
            }
        }
    )", QUrl(QStringLiteral("qrc:/geometry/Checks.qml")));

    const std::unique_ptr<QObject> checks(component.create());
    if (!checks) {
        qCritical().noquote() << component.errorString();
        return 1;
    }

    bool passed = true;
    for (const char *check : {"defaults", "orientations", "shoulderMask", "simultaneous",
                              "smallOpening", "portraitOpening", "emptyOutput", "workspaceDrawer"}) {
        if (!checks->property(check).toBool()) {
            qCritical() << "Frame geometry check failed:" << check;
            passed = false;
        }
    }
    return passed ? 0 : 1;
}

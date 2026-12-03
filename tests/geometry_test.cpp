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
            readonly property frameLayout normal: FrameGeometry.layout(Qt.size(1440, 810), 15, 15, 15, 15, 16, sections)
            readonly property frameLayout portrait: FrameGeometry.layout(Qt.size(300, 900), 15, 15, 15, 15, 16, sections)
            readonly property frameLayout small: FrameGeometry.layout(Qt.size(39, 27), 15, 15, 15, 40, 20, sections)
            readonly property frameLayout invalid: FrameGeometry.layout(Qt.size(0, 0), -1, -1, -1, -1, -2, sections)

            readonly property list<frameSection> crowdedSections: [
                { edge: FrameGeometry.Top, position: 0.65, length: 600, depth: 900 },
                { edge: FrameGeometry.Top, position: 0.35, length: 600, depth: 900 },
                { edge: FrameGeometry.Left, position: 0.2, length: 600, depth: 900 },
                { edge: FrameGeometry.Bottom, position: 0.35, length: 600, depth: 900 }
            ]
            readonly property frameLayout crowded: FrameGeometry.layout(Qt.size(800, 600), 15, 15, 15, 40, 16, crowdedSections)
            readonly property frameLayout workspace: FrameGeometry.layout(Qt.size(1024, 768), 15, 15, 15, 40, 16, [
                { edge: FrameGeometry.Left, position: 0.42, length: 200, depth: 280,
                    shoulderFraction: 1 / 10, activationLength: 216 }
            ])
            readonly property frameLayout primaryBar: FrameGeometry.layout(Qt.size(701, 760), 15, 15, 15, 40, 16, [
                { edge: FrameGeometry.Left, position: 0.06, length: 38, depth: 0, activationLength: 36 },
                { edge: FrameGeometry.Left, position: 0.22, length: 182, depth: 280, activationLength: 168 },
                { edge: FrameGeometry.Left, position: 0.58, length: 220, depth: 280,
                    independentActivation: true, activationLength: 416, shoulderFraction: 0.045 }
            ])
            readonly property bool tallPrimaryStrip: primaryBar.activationBounds(2).height === 416
                && primaryBar.contentBounds(2, 1).width >= 220 && hit(primaryBar, [0, 0, 0], 10, 695) === 2
                && primaryBar.activationBounds(1).bottom <= primaryBar.activationBounds(2).top

            readonly property bool defaults: normal.thickness(FrameGeometry.Left) === 15 && normal.radius === 16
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
            readonly property bool smallOpening: small.thickness(FrameGeometry.Top) === 13
                && small.thickness(FrameGeometry.Bottom) === 13
                && small.thickness(FrameGeometry.Left) === 28 && small.thickness(FrameGeometry.Right) === 10
                && small.radius === 0 && small.contentBounds(3, 1).width === 0
            readonly property bool portraitOpening:
                portrait.contentBounds(3, 1) === Qt.rect(0, 390, 149, 120)
                && portrait.contentBounds(0, 1) === Qt.rect(110, 0, 80, 31)
            readonly property bool emptyOutput: !invalid.visible && invalid.radius === 0
                && invalid.contour([1, 1, 1, 1]) === ""
            readonly property bool workspaceDrawer:
                workspace.thickness(FrameGeometry.Left) === 40
                && workspace.activationBounds(0) === Qt.rect(0, 243, 40, 160)
                && workspace.contentBounds(0, 1) === Qt.rect(0, 243, 248, 160)
                && hit(workspace, [1], 247, 260) === 0
                && hit(workspace, [0], 247, 260) === -1
                && hit(workspace, [1], 248, 260) === -1
            readonly property string asymmetricPath: workspace.contour([0])
            readonly property bool asymmetricCorners: asymmetricPath.endsWith(
                "M56 15 L 993 15 Q 1009 15 1009 31 L 1009 737 Q 1009 753 993 753"
                + " L 56 753 Q 40 753 40 737 L 40 31 Q 40 15 56 15 Z")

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
                              "smallOpening", "portraitOpening", "emptyOutput", "workspaceDrawer",
                              "asymmetricCorners", "tallPrimaryStrip"}) {
        if (!checks->property(check).toBool()) {
            qCritical() << "Frame geometry check failed:" << check;
            passed = false;
        }
    }
    return passed ? 0 : 1;
}

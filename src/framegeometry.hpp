#pragma once

#include <QList>
#include <QObject>
#include <QRectF>
#include <QSizeF>
#include <QtQml/qqmlregistration.h>

#include <array>

struct FrameLayout
{
    Q_GADGET
    QML_VALUE_TYPE(frameLayout)
    Q_PROPERTY(int thickness MEMBER thickness CONSTANT)
    Q_PROPERTY(int radius MEMBER radius CONSTANT)

public:
    Q_INVOKABLE QRectF drawerBounds(int edge, qreal reveal) const;
    Q_INVOKABLE QList<QRectF> inputRects(int activeEdge, qreal reveal) const;
    Q_INVOKABLE QString contour(int activeEdge, qreal reveal) const;

    struct Drawer {
        int start = 0;
        int length = 0;
        int depth = 0;
        int shoulder = 0;
    };

    QSize size;
    int thickness = 0;
    int radius = 0;
    std::array<Drawer, 4> drawers{};
};

class FrameGeometry : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    using QObject::QObject;

    enum Edge : int { Top, Right, Bottom, Left };
    Q_ENUM(Edge)

    Q_INVOKABLE FrameLayout layout(QSizeF output, int thickness, int radius,
                                   int depth, int length) const;
};

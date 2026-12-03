#pragma once

#include <QList>
#include <QObject>
#include <QRectF>
#include <QSizeF>
#include <QtQml/qqmlregistration.h>

#include <array>

struct FrameSectionSpec
{
    Q_GADGET
    QML_VALUE_TYPE(frameSection)
    QML_STRUCTURED_VALUE
    Q_PROPERTY(int edge MEMBER edge)
    Q_PROPERTY(qreal position MEMBER position)
    Q_PROPERTY(int length MEMBER length)
    Q_PROPERTY(int depth MEMBER depth)
    Q_PROPERTY(int activationLength MEMBER activationLength)
    Q_PROPERTY(bool independentActivation MEMBER independentActivation)
    Q_PROPERTY(qreal shoulderFraction MEMBER shoulderFraction)

public:
    int edge = -1;
    qreal position = 0.5;
    int length = 0;
    int depth = 0;
    int activationLength = 0;
    bool independentActivation = false;
    qreal shoulderFraction = 1.0 / 3;
};

struct FrameLayout
{
    Q_GADGET
    QML_VALUE_TYPE(frameLayout)
    Q_PROPERTY(bool visible READ visible CONSTANT)
    Q_PROPERTY(int radius MEMBER radius CONSTANT)

public:
    bool visible() const;
    Q_INVOKABLE int thickness(int edge) const;
    Q_INVOKABLE QRectF activationBounds(int index) const;
    Q_INVOKABLE QRectF contentBounds(int index, qreal reveal) const;
    Q_INVOKABLE QList<QRectF> inputRects(const QList<qreal> &progress) const;
    Q_INVOKABLE int sectionAt(QPointF point, const QList<QRectF> &rects) const;
    Q_INVOKABLE QString contour(const QList<qreal> &progress) const;

    struct Drawer {
        int edge = -1;
        int start = 0;
        int length = 0;
        int depth = 0;
        int shoulder = 0;
        int activationStart = 0;
        int activationLength = 0;
    };

    QSize size;
    std::array<int, 4> edges{};
    int radius = 0;
    QList<Drawer> drawers;
    std::array<QList<qsizetype>, 4> edgeSections;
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

    Q_INVOKABLE FrameLayout layout(QSizeF output, int top, int right, int bottom, int left, int radius,
                                   const QList<FrameSectionSpec> &sections) const;
};

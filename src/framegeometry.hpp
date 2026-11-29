#pragma once

#include <QObject>
#include <QSizeF>
#include <QtQml/qqmlregistration.h>

struct FrameLayout
{
    Q_GADGET
    QML_VALUE_TYPE(frameLayout)
    Q_PROPERTY(int thickness MEMBER thickness CONSTANT)
    Q_PROPERTY(int radius MEMBER radius CONSTANT)
    Q_PROPERTY(int drawerDepth MEMBER drawerDepth CONSTANT)
    Q_PROPERTY(int drawerTop MEMBER drawerTop CONSTANT)
    Q_PROPERTY(int drawerLength MEMBER drawerLength CONSTANT)
    Q_PROPERTY(int shoulder MEMBER shoulder CONSTANT)

public:
    int thickness = 0;
    int radius = 0;
    int drawerDepth = 0;
    int drawerTop = 0;
    int drawerLength = 0;
    int shoulder = 0;
};

class FrameGeometry : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    using QObject::QObject;
    Q_INVOKABLE FrameLayout layout(QSizeF output, int thickness, int radius,
                                   int depth, int length) const;
};

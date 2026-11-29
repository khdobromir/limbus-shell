#include "framegeometry.hpp"

#include <QTextStream>

#include <algorithm>
#include <cmath>
#include <limits>

namespace {
using enum FrameGeometry::Edge;

constexpr int edgeCount = 4;
constexpr int shoulderBands = 16;

// Three equal-length cubics joined with continuous curvature and zero curvature at both ends.
constexpr std::array<qreal, 10> shoulderProfile{0, 0, 0, 1.0 / 6, 1.0 / 3, 2.0 / 3, 5.0 / 6, 1, 1, 1};

int edgeLength(QSize size, int edge)
{
    return edge == Top || edge == Bottom ? size.width() : size.height();
}

QPointF edgePoint(QSize size, int edge, qreal along, qreal inward)
{
    switch (edge) {
    case Top: return {along, inward};
    case Right: return {size.width() - inward, along};
    case Bottom: return {size.width() - along, size.height() - inward};
    case Left: return {inward, size.height() - along};
    }
    Q_UNREACHABLE();
}

QRectF edgeRect(QSize size, int edge, int start, int length, int depth)
{
    const auto first = edgePoint(size, edge, start, 0);
    const auto last = edgePoint(size, edge, start + length, depth);
    return QRectF(first, last).normalized();
}

qreal extension(const FrameLayout &frame, int edge, qreal reveal)
{
    return reveal > 0 ? (frame.drawers[edge].depth - frame.thickness) * std::min(reveal, 1.0) : 0;
}

qreal shoulderDepth(qreal fraction)
{
    const qreal segment = fraction * 3;
    const int index = std::min(2, static_cast<int>(segment));
    const qreal t = segment - index;
    const qreal u = 1 - t;
    const auto *p = shoulderProfile.data() + index * 3;
    return u * u * u * p[0] + 3 * u * u * t * p[1] + 3 * u * t * t * p[2] + t * t * t * p[3];
}
}

FrameLayout FrameGeometry::layout(QSizeF output, int thickness, int radius,
                                  int depth, int length) const
{
    constexpr auto maxDimension = std::numeric_limits<int>::max();
    if (!(output.width() >= 1 && output.height() >= 1
          && output.width() <= maxDimension && output.height() <= maxDimension))
        return {};

    FrameLayout frame;
    frame.size = QSize(static_cast<int>(output.width()), static_cast<int>(output.height()));
    const int smallest = std::min(frame.size.width(), frame.size.height());
    frame.thickness = std::clamp(thickness, 0, (smallest - 1) / 2);
    frame.radius = std::clamp(radius, 0, (smallest - 2 * frame.thickness) / 2);
    for (int edge = 0; edge < edgeCount; ++edge) {
        const int along = edgeLength(frame.size, edge);
        const int across = edgeLength(frame.size, (edge + 1) % edgeCount);
        const int reach = std::clamp(depth, frame.thickness,
                                     across - frame.thickness - std::max(1, frame.radius));
        const int span = std::clamp(length, 0, along - 2 * (frame.thickness + frame.radius));
        if (frame.thickness > 0 && reach > frame.thickness && span >= 4)
            frame.drawers[edge] = {(along - span) / 2, span, reach, span / 3};
    }
    return frame;
}

QRectF FrameLayout::drawerBounds(int edge, qreal reveal) const
{
    if (edge < 0 || edge >= edgeCount || drawers[edge].length == 0)
        return {};

    const auto &drawer = drawers[edge];
    const qreal extra = extension(*this, edge, reveal);
    const int inset = extra > 0 ? 0 : drawer.shoulder;
    return edgeRect(size, edge, drawer.start + inset, drawer.length - 2 * inset,
                    thickness + static_cast<int>(std::ceil(extra)));
}

QList<QRectF> FrameLayout::inputRects(int activeEdge, qreal reveal) const
{
    QList<QRectF> rects(edgeCount + shoulderBands);
    for (int edge = 0; edge < edgeCount; ++edge)
        rects[edge] = drawerBounds(edge, 0);

    if (activeEdge < 0 || activeEdge >= edgeCount || drawers[activeEdge].length == 0)
        return rects;

    const qreal extra = extension(*this, activeEdge, reveal);
    if (extra <= 0)
        return rects;

    const auto &drawer = drawers[activeEdge];
    const int bands = std::min(shoulderBands, drawer.shoulder);
    for (int band = 0; band < bands; ++band) {
        const int inset = qint64(drawer.shoulder) * band / bands;
        const int next = qint64(drawer.shoulder) * (band + 1) / bands;
        // Use the deeper end of each band so visible shoulders never lose hover.
        // shortcut: the mask extends by up to one band, refine if the step is noticeable.
        const int depth = thickness + static_cast<int>(std::ceil(extra * shoulderDepth(qreal(next) / drawer.shoulder)));
        rects[edgeCount + band] = edgeRect(size, activeEdge, drawer.start + inset,
                                           drawer.length - 2 * inset, depth);
    }
    return rects;
}

QString FrameLayout::contour(int activeEdge, qreal reveal) const
{
    if (thickness == 0)
        return {};

    QString path;
    QTextStream stream(&path);
    stream.setRealNumberPrecision(std::numeric_limits<qreal>::max_digits10);
    stream << "M0 0 H" << size.width() << " V" << size.height() << " H0 Z M"
           << thickness + radius << ' ' << thickness;

    for (int edge = 0; edge < edgeCount; ++edge) {
        const auto point = [&](qreal along, qreal inward) {
            const auto mapped = edgePoint(size, edge, along, inward);
            stream << ' ' << mapped.x() << ' ' << mapped.y();
        };

        const auto &drawer = drawers[edge];
        const qreal extra = edge == activeEdge && drawer.length > 0 ? extension(*this, edge, reveal) : 0;
        if (extra > 0) {
            stream << " L";
            point(drawer.start, thickness);
            for (int side = 0; side < 2; ++side) {
                if (side == 1) {
                    stream << " L";
                    point(drawer.start + drawer.length - drawer.shoulder, thickness + extra);
                }
                const int start = side == 0 ? drawer.start : drawer.start + drawer.length - drawer.shoulder;
                for (int i = 1; i <= 9; ++i) {
                    if (i % 3 == 1)
                        stream << " C";
                    point(start + drawer.shoulder * (i / 9.0),
                          thickness + extra * shoulderProfile[side == 0 ? i : 9 - i]);
                }
            }
        }

        const int corner = edgeLength(size, edge) - thickness;
        stream << " L";
        point(corner - radius, thickness);
        if (radius > 0) {
            stream << " Q";
            point(corner, thickness);
            point(corner, thickness + radius);
        }
    }
    stream << " Z";
    return path;
}

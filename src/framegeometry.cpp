#include "framegeometry.hpp"

#include <QTextStream>

#include <algorithm>
#include <cmath>
#include <limits>
#include <numeric>
#include <utility>

namespace {
using enum FrameGeometry::Edge;

constexpr int edgeCount = 4;
constexpr int shoulderBands = 16;
constexpr int rectsPerSection = 1 + shoulderBands;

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

QRectF edgeRect(QSize size, int edge, int start, int length, qreal depth)
{
    const auto first = edgePoint(size, edge, start, 0);
    const auto last = edgePoint(size, edge, start + length, depth);
    return QRectF(first, last).normalized();
}

qreal extension(const FrameLayout::Drawer &drawer, int thickness, qreal reveal)
{
    return reveal > 0 ? (drawer.depth - thickness) * std::min(reveal, 1.0) : 0;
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
                                  const QList<FrameSectionSpec> &sections) const
{
    FrameLayout frame;
    frame.drawers.resize(sections.size());
    constexpr auto maxDimension = std::numeric_limits<int>::max();
    if (!(output.width() >= 1 && output.height() >= 1
          && output.width() <= maxDimension && output.height() <= maxDimension))
        return frame;

    frame.size = QSize(static_cast<int>(output.width()), static_cast<int>(output.height()));
    const int smallest = std::min(frame.size.width(), frame.size.height());
    frame.thickness = std::clamp(thickness, 0, (smallest - 1) / 2);
    frame.radius = std::clamp(radius, 0, (smallest - 2 * frame.thickness) / 2);
    for (int edge = 0; edge < edgeCount; ++edge) {
        const int along = edgeLength(frame.size, edge);
        const int across = edgeLength(frame.size, (edge + 1) % edgeCount);
        const int corner = frame.thickness + frame.radius;
        QList<std::pair<int, qsizetype>> centers;
        for (qsizetype index = 0; index < sections.size(); ++index) {
            const auto &section = sections[index];
            if (section.edge != edge || section.length < 4 || section.depth <= frame.thickness
                || !std::isfinite(section.position))
                continue;
            const int position = qRound(std::clamp(section.position, 0.0, 1.0) * along);
            const int clockwise = edge == Bottom || edge == Left ? along - position : position;
            centers.append({std::clamp(clockwise, corner, along - corner), index});
        }
        std::ranges::sort(centers);

        int first = corner;
        for (qsizetype i = 0; i < centers.size(); ++i) {
            const auto [center, index] = centers[i];
            const int last = i + 1 < centers.size() ? std::midpoint(center, centers[i + 1].first)
                                                    : along - corner;
            const auto &section = sections[index];
            const int span = std::min(section.length, last - first);
            const int start = std::clamp(center - span / 2, first, last - span);
            first = last;
            // Midpoints separate neighbors. Diagonals and the output midpoint separate edges.
            const int reach = std::min({section.depth, start, along - start - span, (across - 1) / 2});
            if (frame.thickness == 0 || reach <= frame.thickness || span < 4)
                continue;

            const qreal fraction = std::isfinite(section.shoulderFraction)
                ? std::clamp(section.shoulderFraction, 0.0, 1.0 / 3) : 1.0 / 3;
            const int shoulder = std::clamp(static_cast<int>(span * fraction), 1, span / 3);
            const int plateau = span - 2 * shoulder;
            const int activation = section.activationLength > 0 ? std::min(section.activationLength, plateau)
                                                                : plateau;
            frame.drawers[index] = {edge, start, span, reach, shoulder, activation};
            frame.edgeSections[edge].append(index);
        }
    }
    return frame;
}

QRectF FrameLayout::activationBounds(int index) const
{
    const auto drawer = drawers.value(index);
    if (drawer.length == 0)
        return {};

    return edgeRect(size, drawer.edge, drawer.start + (drawer.length - drawer.activationLength) / 2,
                    drawer.activationLength, thickness);
}

QRectF FrameLayout::contentBounds(int index, qreal reveal) const
{
    const auto drawer = drawers.value(index);
    if (drawer.length == 0)
        return {};

    return edgeRect(size, drawer.edge, drawer.start + drawer.shoulder, drawer.length - 2 * drawer.shoulder,
                    thickness + extension(drawer, thickness, reveal));
}

QList<QRectF> FrameLayout::inputRects(const QList<qreal> &progress) const
{
    QList<QRectF> rects(drawers.size() * rectsPerSection);
    for (qsizetype index = 0; index < drawers.size(); ++index) {
        const auto &drawer = drawers[index];
        if (drawer.length == 0)
            continue;

        const auto offset = index * rectsPerSection;
        rects[offset] = activationBounds(static_cast<int>(index));
        const qreal extra = extension(drawer, thickness, progress.value(index));
        if (extra <= 0)
            continue;

        const int bands = std::min(shoulderBands, drawer.shoulder);
        for (int band = 0; band < bands; ++band) {
            const int inset = qint64(drawer.shoulder) * band / bands;
            const int next = qint64(drawer.shoulder) * (band + 1) / bands;
            // shortcut: sample the deeper end to keep shoulders interactive, refine if the step is noticeable.
            const int depth = thickness + static_cast<int>(std::ceil(extra * shoulderDepth(qreal(next) / drawer.shoulder)));
            rects[offset + 1 + band] = edgeRect(size, drawer.edge, drawer.start + inset,
                                                drawer.length - 2 * inset, depth);
        }
    }
    return rects;
}

int FrameLayout::sectionAt(QPointF point, const QList<QRectF> &rects) const
{
    for (qsizetype i = 0; i < rects.size(); ++i) {
        const auto &rect = rects[i];
        if (point.x() >= rect.left() && point.x() < rect.right()
            && point.y() >= rect.top() && point.y() < rect.bottom())
            return static_cast<int>(i / rectsPerSection);
    }
    return -1;
}

QString FrameLayout::contour(const QList<qreal> &progress) const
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

        for (const qsizetype index : edgeSections[edge]) {
            const auto &drawer = drawers[index];
            const qreal extra = extension(drawer, thickness, progress.value(index));
            if (extra <= 0)
                continue;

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

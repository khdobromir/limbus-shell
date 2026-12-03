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

void fitOppositeEdges(int &first, int &second, int dimension)
{
    first = std::max(first, 0);
    second = std::max(second, 0);
    const qint64 total = qint64(first) + second;
    const int available = dimension - 1;
    if (total > available) {
        first = static_cast<int>((qint64(available) * first + total / 2) / total);
        second = available - first;
    }
}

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

FrameLayout FrameGeometry::layout(QSizeF output, int top, int right, int bottom, int left, int radius,
                                  const QList<FrameSectionSpec> &sections) const
{
    FrameLayout frame;
    frame.drawers.resize(sections.size());
    constexpr auto maxDimension = std::numeric_limits<int>::max();
    if (!(output.width() >= 1 && output.height() >= 1
          && output.width() <= maxDimension && output.height() <= maxDimension))
        return frame;

    frame.size = QSize(static_cast<int>(output.width()), static_cast<int>(output.height()));
    frame.edges = {top, right, bottom, left};
    fitOppositeEdges(frame.edges[Left], frame.edges[Right], frame.size.width());
    fitOppositeEdges(frame.edges[Top], frame.edges[Bottom], frame.size.height());
    frame.radius = std::clamp(radius, 0, std::min(frame.size.width() - frame.edges[Left] - frame.edges[Right],
                                                frame.size.height() - frame.edges[Top] - frame.edges[Bottom]) / 2);
    for (int edge = 0; edge < edgeCount; ++edge) {
        const int along = edgeLength(frame.size, edge);
        const int across = edgeLength(frame.size, (edge + 1) % edgeCount);
        const int thickness = frame.edges[edge];
        if (thickness == 0)
            continue;
        const int previous = frame.edges[(edge + 3) % edgeCount];
        const int next = frame.edges[(edge + 1) % edgeCount];
        const int opposite = frame.edges[(edge + 2) % edgeCount];
        const int firstTangent = previous + frame.radius;
        const int lastTangent = along - next - frame.radius;
        QList<std::pair<int, qsizetype>> centers;
        for (qsizetype index = 0; index < sections.size(); ++index) {
            const auto &section = sections[index];
            if (section.edge != edge || section.length < 4 || (section.depth <= thickness && !section.activationLength)
                || !std::isfinite(section.position))
                continue;
            const int position = qRound(std::clamp(section.position, 0.0, 1.0) * along);
            const int clockwise = edge == Bottom || edge == Left ? along - position : position;
            centers.append({std::clamp(clockwise, firstTangent, lastTangent), index});
        }
        std::ranges::sort(centers);

        int first = firstTangent;
        for (qsizetype i = 0; i < centers.size(); ++i) {
            const auto [center, index] = centers[i];
            const int last = i + 1 < centers.size() ? std::midpoint(center, centers[i + 1].first)
                                                    : lastTangent;
            const auto &section = sections[index];
            const int span = std::min(section.length, last - first);
            const int start = std::clamp(center - span / 2, first, last - span);
            const int slotStart = first;
            first = last;
            // Divide the inner opening by its corner diagonals and midlines.
            const int clearance = std::min({start - previous, along - next - start - span,
                                            (across - thickness - opposite - 1) / 2});
            const int reach = std::min(section.depth, thickness + clearance);
            if (span < 4 || (reach <= thickness && section.activationLength <= 0))
                continue;

            const qreal fraction = std::isfinite(section.shoulderFraction)
                ? std::clamp(section.shoulderFraction, 0.0, 1.0 / 3) : 1.0 / 3;
            const int shoulder = std::clamp(static_cast<int>(span * fraction), 1, span / 3);
            const int plateau = span - 2 * shoulder;
            const int activation = section.activationLength <= 0 ? plateau : std::min(section.activationLength,
                section.independentActivation ? last - slotStart : plateau);
            const int activationStart = section.independentActivation
                ? std::clamp(center - activation / 2, slotStart, last - activation)
                : start + (span - activation) / 2;
            frame.drawers[index] = {edge, start, span, std::max(thickness, reach), shoulder, activationStart, activation};
            frame.edgeSections[edge].append(index);
        }
    }
    return frame;
}

bool FrameLayout::visible() const
{
    return std::ranges::any_of(edges, [](int depth) { return depth > 0; });
}

int FrameLayout::thickness(int edge) const
{
    return edge >= 0 && edge < edgeCount ? edges[edge] : 0;
}

QRectF FrameLayout::activationBounds(int index) const
{
    const auto drawer = drawers.value(index);
    if (drawer.length == 0)
        return {};

    return edgeRect(size, drawer.edge, drawer.activationStart,
                    drawer.activationLength, edges[drawer.edge]);
}

QRectF FrameLayout::contentBounds(int index, qreal reveal) const
{
    const auto drawer = drawers.value(index);
    if (drawer.length == 0)
        return {};

    const int thickness = edges[drawer.edge];
    if (drawer.depth == thickness)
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
        const int thickness = edges[drawer.edge];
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
    if (!visible())
        return {};

    QString path;
    QTextStream stream(&path);
    stream.setRealNumberPrecision(std::numeric_limits<qreal>::max_digits10);
    stream << "M0 0 H" << size.width() << " V" << size.height() << " H0 Z M"
           << edges[Left] + radius << ' ' << edges[Top];

    for (int edge = 0; edge < edgeCount; ++edge) {
        const int thickness = edges[edge];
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

        const int corner = edgeLength(size, edge) - edges[(edge + 1) % edgeCount];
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

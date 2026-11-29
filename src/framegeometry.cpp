#include "framegeometry.hpp"

#include <algorithm>
#include <limits>

FrameLayout FrameGeometry::layout(QSizeF output, int thickness, int radius,
                                  int depth, int length) const
{
    constexpr auto maxDimension = std::numeric_limits<int>::max();
    if (!output.isValid() || output.width() < 1 || output.height() < 1
        || output.width() > maxDimension || output.height() > maxDimension)
        return {};

    const int width = static_cast<int>(output.width());
    const int height = static_cast<int>(output.height());
    const int edge = std::clamp(thickness, 0, (std::min(width, height) - 1) / 2);
    const int openingWidth = width - 2 * edge;
    const int openingHeight = height - 2 * edge;
    const int corner = std::clamp(radius, 0, std::min(openingWidth, openingHeight) / 2);
    const int reach = std::clamp(depth, edge, width - edge - std::max(1, corner));
    const int span = std::clamp(length, 0, openingHeight - 2 * corner);
    if (edge == 0 || reach == edge || span < 4)
        return {edge, corner, edge, height / 2};

    return {edge, corner, reach, (height - span) / 2, span, span / 4};
}

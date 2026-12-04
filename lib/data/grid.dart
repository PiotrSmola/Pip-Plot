// Plot grid: cell coordinates of bed rectangles and the rule that beds stay
// inside their plot's grid and never overlap within one season.
import 'dart:math' as math;

typedef GridRect = math.Rectangle<int>;

bool insideGrid(GridRect rect, int columns, int rows) =>
    rect.left >= 0 &&
    rect.top >= 0 &&
    rect.width > 0 &&
    rect.height > 0 &&
    rect.left + rect.width <= columns &&
    rect.top + rect.height <= rows;

bool cellsOverlap(GridRect a, GridRect b) =>
    a.left < b.left + b.width &&
    a.left + a.width > b.left &&
    a.top < b.top + b.height &&
    a.top + a.height > b.top;

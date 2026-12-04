// Schematic plot grid: cell coordinates of bed rectangles and the rule that
// beds stay inside the grid and never overlap within one season.
import 'dart:math' as math;

const gridSize = 12;

typedef GridRect = math.Rectangle<int>;

bool insideGrid(GridRect rect) =>
    rect.left >= 0 &&
    rect.top >= 0 &&
    rect.width > 0 &&
    rect.height > 0 &&
    rect.left + rect.width <= gridSize &&
    rect.top + rect.height <= gridSize;

bool cellsOverlap(GridRect a, GridRect b) =>
    a.left < b.left + b.width &&
    a.left + a.width > b.left &&
    a.top < b.top + b.height &&
    a.top + a.height > b.top;

/// Discoverable colours and shapes for the Color Cove game (Step 2c).
///
/// Pure data — colours are stored as ARGB ints (like [WordCategory])
/// so this file needs no Flutter import.
class CoveColor {
  const CoveColor({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  final String id;
  final String name;

  /// ARGB colour value for the swatch.
  final int colorValue;
}

/// The eight colours of the cove. Names and values match the Words
/// World colour category so the two games stay consistent.
const List<CoveColor> coveColors = [
  CoveColor(id: 'cove_red', name: 'Red', colorValue: 0xFFE53935),
  CoveColor(id: 'cove_blue', name: 'Blue', colorValue: 0xFF1E88E5),
  CoveColor(id: 'cove_yellow', name: 'Yellow', colorValue: 0xFFFDD835),
  CoveColor(id: 'cove_green', name: 'Green', colorValue: 0xFF43A047),
  CoveColor(id: 'cove_orange', name: 'Orange', colorValue: 0xFFFB8C00),
  CoveColor(id: 'cove_purple', name: 'Purple', colorValue: 0xFF8E24AA),
  CoveColor(id: 'cove_pink', name: 'Pink', colorValue: 0xFFEC407A),
  CoveColor(id: 'cove_brown', name: 'Brown', colorValue: 0xFF8D6E63),
];

/// The six shapes of the cove.
enum CoveShapeKind { circle, square, triangle, star, heart, rectangle }

class CoveShape {
  const CoveShape({
    required this.id,
    required this.name,
    required this.kind,
    required this.colorValue,
  });

  final String id;
  final String name;
  final CoveShapeKind kind;

  /// ARGB colour value the shape is drawn in.
  final int colorValue;
}

const List<CoveShape> coveShapes = [
  CoveShape(
      id: 'cove_circle',
      name: 'Circle',
      kind: CoveShapeKind.circle,
      colorValue: 0xFF2EC4B6),
  CoveShape(
      id: 'cove_square',
      name: 'Square',
      kind: CoveShapeKind.square,
      colorValue: 0xFFFF8A65),
  CoveShape(
      id: 'cove_triangle',
      name: 'Triangle',
      kind: CoveShapeKind.triangle,
      colorValue: 0xFFFFB300),
  CoveShape(
      id: 'cove_star',
      name: 'Star',
      kind: CoveShapeKind.star,
      colorValue: 0xFFFFC93D),
  CoveShape(
      id: 'cove_heart',
      name: 'Heart',
      kind: CoveShapeKind.heart,
      colorValue: 0xFFEC407A),
  CoveShape(
      id: 'cove_rectangle',
      name: 'Rectangle',
      kind: CoveShapeKind.rectangle,
      colorValue: 0xFF9B7EDE),
];

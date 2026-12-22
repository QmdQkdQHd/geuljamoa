enum TileType { consonant, vowel }

class Tile {
  final String id;
  final String letter;
  final TileType type;
  bool isSelected;

  Tile({
    required this.id,
    required this.letter,
    required this.type,
    this.isSelected = false,
  });

  Tile copyWith({
    String? id,
    String? letter,
    TileType? type,
    bool? isSelected,
  }) {
    return Tile(
      id: id ?? this.id,
      letter: letter ?? this.letter,
      type: type ?? this.type,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}
import '../models/tile.dart';
import '../utils/hangul_assembler.dart';

class WordMatch {
  final String word;
  final List<Tile> tiles;

  WordMatch(this.word, this.tiles);

  String get letters => tiles.map((tile) => tile.letter).join();
}

/// 사전 단어를 타일 순서로 찾습니다.
/// ㅎㅏㄱㄱㅛ는 '하꾜'로도 '학교'로도 읽히므로, 글자를 조합하지 않고 사전에 있는 쪽으로 읽습니다.
class WordIndex {
  static final Map<String, String> _wordByTiles = {};
  static List<String> _shortestFirst = [];

  static bool get isEmpty => _wordByTiles.isEmpty;

  static void load(Iterable<String> words) {
    _wordByTiles.clear();
    for (final word in words) {
      if (word.length < 2) continue;
      _wordByTiles.putIfAbsent(HangulAssembler.toTiles(word), () => word);
    }
    // 섞지 않으면 AI와 힌트가 늘 가나다순으로 앞선 단어만 고릅니다.
    _shortestFirst = _wordByTiles.keys.toList()
      ..shuffle()
      ..sort((a, b) => a.length.compareTo(b.length));
  }

  static String? wordFor(List<Tile> tiles) =>
      _wordByTiles[tiles.map((tile) => tile.letter).join()];

  /// [tiles]에서 최대 [maxTiles]개를 골라 [ending] 앞에 놓았을 때 만들어지는 단어를 짧은 것부터 찾습니다.
  /// 같은 글자의 타일이 여러 개면 [tiles]에서 앞에 있는 것부터 씁니다.
  /// [among]은 짧은 것부터 정렬된 후보이며, 없으면 사전 전체에서 찾습니다.
  static List<WordMatch> find(
    List<Tile> tiles, {
    List<Tile> ending = const [],
    int maxTiles = 6,
    Iterable<String>? among,
  }) {
    final byLetter = <int, List<Tile>>{};
    for (final tile in tiles) {
      byLetter.putIfAbsent(tile.letter.codeUnitAt(0), () => []).add(tile);
    }
    final endingLetters = ending.map((tile) => tile.letter).join();

    final matches = <WordMatch>[];
    for (final letters in among ?? _shortestFirst) {
      final needed = letters.length - ending.length;
      if (needed > maxTiles || needed > tiles.length) break;
      if (needed < 1 || !letters.endsWith(endingLetters)) continue;

      final used = <int, int>{};
      final picked = <Tile>[];
      for (int i = 0; i < needed; i++) {
        final letter = letters.codeUnitAt(i);
        final available = byLetter[letter];
        final next = used[letter] ?? 0;
        if (available == null || next == available.length) break;
        picked.add(available[next]);
        used[letter] = next + 1;
      }
      if (picked.length == needed) {
        matches.add(WordMatch(_wordByTiles[letters]!, [...picked, ...ending]));
      }
    }
    return matches;
  }
}

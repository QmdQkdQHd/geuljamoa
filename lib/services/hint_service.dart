import '../models/tile.dart';
import 'board_engine.dart';
import 'word_index.dart';

class HintResult {
  final String word;
  final List<Tile> matchedTiles;
  final int? unpackGroupIndex;
  final String? unpackedWord;
  final List<String>? additionalWords;
  final List<List<Tile>>? additionalNewGroups;

  HintResult({
    required this.word,
    required this.matchedTiles,
    this.unpackGroupIndex,
    this.unpackedWord,
    this.additionalWords,
    this.additionalNewGroups,
  });
}

class HintService {
  static Future<HintResult?> findComprehensiveHint({
    required List<Tile> myHand,
    required List<Tile> workingPool,
    required List<List<Tile>> boardGroups,
  }) async {
    // 💡 1. 이미 임시작업대에 타일이 있다면, 작업대 타일을 100% 소진하면서 + 내 손패 타일을 최소 1개 이상 사용하는 힌트 탐색
    if (workingPool.isNotEmpty) {
      HintResult? poolHint = _findWordSetToClearRequired(
        requiredTiles: workingPool,
        myHand: myHand,
        unpackIndex: null,
        unpackedWord: null,
      );
      if (poolHint != null) return poolHint;
    } else {
      // 작업대가 비어있을 때는 내 손패로만 완성 가능한 힌트 탐색
      HintResult? directHint = _findWordSetToClearRequired(
        requiredTiles: [],
        myHand: myHand,
        unpackIndex: null,
        unpackedWord: null,
      );
      if (directHint != null) return directHint;
    }

    // 💡 2. 바닥 단어를 해체(Unpack)하여 작업대의 모든 타일을 100% 소진 + 내 손패 타일을 최소 1개 이상 사용하는 힌트 탐색
    for (int i = 0; i < boardGroups.length; i++) {
      List<Tile> targetGroup = boardGroups[i];
      String originalWord = BoardEngine.assembleWord(targetGroup);

      List<Tile> requiredTiles = [...workingPool, ...targetGroup];

      HintResult? unpackHint = _findWordSetToClearRequired(
        requiredTiles: requiredTiles,
        myHand: myHand,
        unpackIndex: i,
        unpackedWord: originalWord,
      );

      if (unpackHint != null) return unpackHint;
    }

    return null;
  }

  /// 💡 작업대/해체그룹 타일을 100% 소진하면서, 동시에 내 손패(myHand) 타일을 최소 1개 이상 사용하는 조합만 탐색
  static HintResult? _findWordSetToClearRequired({
    required List<Tile> requiredTiles,
    required List<Tile> myHand,
    required int? unpackIndex,
    required String? unpackedWord,
  }) {
    // 작업대 타일을 앞에 두면 같은 글자 중에서 작업대 타일을 먼저 씁니다.
    final words = WordIndex.find([...requiredTiles, ...myHand]);

    // A. 1개 단어로 작업대 타일을 모두 소진하는 경우
    for (final match in words) {
      if (match.tiles.length > requiredTiles.length &&
          _without(requiredTiles, match.tiles).isEmpty) {
        return HintResult(
          word: match.word,
          matchedTiles: match.tiles,
          unpackGroupIndex: unpackIndex,
          unpackedWord: unpackedWord,
        );
      }
    }

    // B. 2개 단어로 나뉘어 작업대 타일을 완벽 소진하는 경우
    if (requiredTiles.isEmpty) return null;
    final candidates = words.map((match) => match.letters).toList();
    for (final first in words) {
      // 두 단어 중 하나는 첫 번째 작업대 타일을 쓰므로 그 단어를 먼저 고릅니다.
      if (!first.tiles.contains(requiredTiles.first)) continue;
      final stillRequired = _without(requiredTiles, first.tiles);
      final seconds = WordIndex.find(
        [...stillRequired, ..._without(myHand, first.tiles)],
        among: candidates.where((c) => c.length >= stillRequired.length),
      );
      for (final second in seconds) {
        if (first.tiles.length + second.tiles.length > requiredTiles.length &&
            _without(stillRequired, second.tiles).isEmpty) {
          return HintResult(
            word: first.word,
            matchedTiles: first.tiles,
            unpackGroupIndex: unpackIndex,
            unpackedWord: unpackedWord,
            additionalWords: [second.word],
            additionalNewGroups: [second.tiles],
          );
        }
      }
    }

    return null;
  }

  static List<Tile> _without(List<Tile> tiles, List<Tile> used) =>
      tiles.where((tile) => !used.contains(tile)).toList();
}

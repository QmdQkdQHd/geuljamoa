import '../models/tile.dart';
import 'board_engine.dart';
import 'db_helper.dart';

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
      HintResult? poolHint = await _findWordSetToClearRequired(
        availableTiles: [...myHand, ...workingPool],
        requiredTiles: workingPool,
        myHand: myHand,
        unpackIndex: null,
        unpackedWord: null,
      );
      if (poolHint != null) return poolHint;
    } else {
      // 작업대가 비어있을 때는 내 손패로만 완성 가능한 힌트 탐색
      HintResult? directHint = await _findWordSetToClearRequired(
        availableTiles: myHand,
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
      List<Tile> availableTiles = [...myHand, ...workingPool, ...targetGroup];

      HintResult? unpackHint = await _findWordSetToClearRequired(
        availableTiles: availableTiles,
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
  static Future<HintResult?> _findWordSetToClearRequired({
    required List<Tile> availableTiles,
    required List<Tile> requiredTiles,
    required List<Tile> myHand,
    required int? unpackIndex,
    required String? unpackedWord,
  }) async {
    Set<String> reqIds = requiredTiles.map((t) => t.id).toSet();
    Set<String> myHandIds = myHand.map((t) => t.id).toSet();
    int n = availableTiles.length;

    // A. 1개 단어로 작업대 타일을 모두 소진하는 경우
    for (int len1 = 2; len1 <= n && len1 <= 6; len1++) {
      List<List<Tile>> perms1 = _getPermutations(availableTiles, len1);
      for (var w1 in perms1) {
        Set<String> w1Ids = w1.map((t) => t.id).toSet();

        // 💡 핵심 조건: 내 손패(myHand) 타일이 최소 1개 이상 쓰이지 않은 힌트는 제외!
        if (w1Ids.intersection(myHandIds).isEmpty) continue;

        String word1Str = BoardEngine.assembleWord(w1);
        bool isValid1 = await DbHelper.isWordValid(word1Str);
        if (!isValid1) continue;

        Set<String> remReq1 = reqIds.difference(w1Ids);

        // 필수 작업대 타일이 남김없이 완전히 소비되었을 때
        if (remReq1.isEmpty) {
          return HintResult(
            word: word1Str,
            matchedTiles: w1,
            unpackGroupIndex: unpackIndex,
            unpackedWord: unpackedWord,
          );
        }

        // B. 2개 단어로 나뉘어 작업대 타일을 완벽 소진하는 경우
        if (reqIds.isNotEmpty) {
          if (remReq1.length < reqIds.length) {
            List<Tile> remAvail1 = availableTiles.where((t) => !w1Ids.contains(t.id)).toList();

            for (int len2 = 2; len2 <= remAvail1.length && len2 <= 6; len2++) {
              List<List<Tile>> perms2 = _getPermutations(remAvail1, len2);
              for (var w2 in perms2) {
                Set<String> w2Ids = w2.map((t) => t.id).toSet();

                // w1과 w2 전체를 합쳐서 내 손패 타일이 최소 1개 이상 쓰였는지 확인
                Set<String> combinedUsedIds = {...w1Ids, ...w2Ids};
                if (combinedUsedIds.intersection(myHandIds).isEmpty) continue;

                String word2Str = BoardEngine.assembleWord(w2);
                bool isValid2 = await DbHelper.isWordValid(word2Str);
                if (!isValid2) continue;

                Set<String> remReq2 = remReq1.difference(w2Ids);

                // 2번째 단어까지 포함해 작업대 타일이 0개로 완벽히 소진됨
                if (remReq2.isEmpty) {
                  return HintResult(
                    word: word1Str,
                    matchedTiles: w1,
                    unpackGroupIndex: unpackIndex,
                    unpackedWord: unpackedWord,
                    additionalWords: [word2Str],
                    additionalNewGroups: [w2],
                  );
                }
              }
            }
          }
        }
      }
    }

    return null;
  }

  static List<List<Tile>> _getPermutations(List<Tile> list, int length) {
    List<List<Tile>> result = [];
    void permute(List<Tile> current, List<Tile> remaining) {
      if (current.length == length) {
        result.add(List.from(current));
        return;
      }
      for (int i = 0; i < remaining.length; i++) {
        List<Tile> nextCurrent = List.from(current)..add(remaining[i]);
        List<Tile> nextRemaining = List.from(remaining)..removeAt(i);
        permute(nextCurrent, nextRemaining);
      }
    }
    permute([], list);
    return result;
  }
}
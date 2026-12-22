import 'dart:math';
import '../models/tile.dart';
import '../models/ai_difficulty.dart';
import 'tile_deck_manager.dart';
import 'board_engine.dart';
import 'db_helper.dart';
import 'score_calculator.dart';

class AiTurnResult {
  final int scoreGained;
  final String message;

  AiTurnResult({
    required this.scoreGained,
    required this.message,
  });
}

/// 💡 AI가 낼 수 있는 '완전체 수(Legal Move)' 데이터 클래스
class AiMoveCandidate {
  final List<Tile> usedHandTiles;
  final int? unpackGroupIndex;
  final List<List<Tile>> newWordGroups;
  final int totalScore;

  AiMoveCandidate({
    required this.usedHandTiles,
    this.unpackGroupIndex,
    required this.newWordGroups,
    required this.totalScore,
  });
}

class AiOpponentService {
  List<Tile> aiHand = [];
  final AiDifficulty difficulty;

  AiOpponentService({this.difficulty = AiDifficulty.medium});

  void initHand(TileDeckManager deckManager) {
    aiHand = deckManager.drawInitialHand();
  }

  Future<AiTurnResult> playTurn({
    required TileDeckManager deckManager,
    required BoardEngine boardEngine,
  }) async {
    boardEngine.saveSnapshot();

    // 쉬움 난이도: 30% 확률로 낼 수 있어도 그냥 타일 1개 뽑고 패스 (실수 연출)
    if (difficulty == AiDifficulty.easy && Random().nextDouble() < 0.3) {
      return _drawTileAndPass(deckManager);
    }

    // 1단계: 난이도 규칙에 맞는 100% 정식 후보 수(Candidate Moves) 전수 수집
    List<AiMoveCandidate> candidates = await _generateLegalCandidates(boardEngine);

    // 2단계: 후보 수가 없으면 타일 뽑기
    if (candidates.isEmpty) {
      boardEngine.restoreSnapshot();
      return _drawTileAndPass(deckManager);
    }

    // 3단계: 난이도별 최적의 수 1개 선택
    AiMoveCandidate selectedMove = _selectBestMoveByDifficulty(candidates);

    // 4단계: 선택된 수를 보드에 완전 반영
    if (selectedMove.unpackGroupIndex != null) {
      boardEngine.unpackGroup(selectedMove.unpackGroupIndex!);
    }

    Set<String> usedIds = selectedMove.usedHandTiles.map((t) => t.id).toSet();
    aiHand.removeWhere((t) => usedIds.contains(t.id));
    boardEngine.workingPool.clear(); // 완전체 후보이므로 작업대는 무조건 0개

    List<List<Tile>> updatedBoard = List.from(boardEngine.boardGroups);
    updatedBoard.addAll(selectedMove.newWordGroups);
    boardEngine.setBoardGroups(updatedBoard);

    List<String> wordsCreated = selectedMove.newWordGroups
        .map((g) => BoardEngine.assembleWord(g))
        .toList();

    String wordStr = wordsCreated.map((w) => "'$w'").join(", ");

    return AiTurnResult(
      scoreGained: selectedMove.totalScore,
      message: "AI가 $wordStr 단어를 만들어 바닥에 내려놓았습니다! (+${selectedMove.totalScore}점)",
    );
  }

  /// 💡 1단계: 100% 유효한 수(Move)만 수집하는 엔진
  Future<List<AiMoveCandidate>> _generateLegalCandidates(BoardEngine boardEngine) async {
    List<AiMoveCandidate> candidates = [];

    // A. Direct Move (손패로만 단어 생성 - 모든 난이도 허용)
    await _searchDirectMoves(candidates);

    // B. Unpack Move (바닥 쪼개기 - 보통, 어려움, 매우 어려움 허용)
    if (difficulty != AiDifficulty.easy) {
      await _searchUnpackMoves(candidates, boardEngine);
    }

    return candidates;
  }

  Future<void> _searchDirectMoves(List<AiMoveCandidate> candidates) async {
    int maxLen = (difficulty == AiDifficulty.easy) ? 3 : 6;

    for (int len = 2; len <= aiHand.length && len <= maxLen; len++) {
      List<List<Tile>> perms = _getPermutations(aiHand, len);
      for (var p in perms) {
        String word = BoardEngine.assembleWord(p);
        bool isValid = await DbHelper.isWordValid(word);
        if (isValid) {
          int score = ScoreCalculator.calculateWordScore(word);
          candidates.add(AiMoveCandidate(
            usedHandTiles: p,
            newWordGroups: [p.map((t) => t.copyWith(isSelected: false)).toList()],
            totalScore: score,
          ));
        }
      }
    }
  }

  Future<void> _searchUnpackMoves(List<AiMoveCandidate> candidates, BoardEngine boardEngine) async {
    for (int i = 0; i < boardEngine.boardGroups.length; i++) {
      List<Tile> targetGroup = boardEngine.boardGroups[i];

      // 손패에서 최소 1개 이상 사용하여 쪼개진 타일 전체를 소비하는 단어 검색
      for (int handCount = 1; handCount <= aiHand.length && handCount <= 4; handCount++) {
        List<List<Tile>> handPerms = _getPermutations(aiHand, handCount);

        for (var hP in handPerms) {
          List<Tile> combined = [...hP, ...targetGroup];
          String word = BoardEngine.assembleWord(combined);

          bool isValid = await DbHelper.isWordValid(word);
          if (isValid) {
            int score = ScoreCalculator.calculateWordScore(word) + 5; // 쪼개기 보너스 +5점
            candidates.add(AiMoveCandidate(
              usedHandTiles: hP,
              unpackGroupIndex: i,
              newWordGroups: [combined.map((t) => t.copyWith(isSelected: false)).toList()],
              totalScore: score,
            ));
          }
        }
      }
    }
  }

  /// 💡 2단계: 난이도 전략에 맞게 가장 적절한 수 선별
  AiMoveCandidate _selectBestMoveByDifficulty(List<AiMoveCandidate> candidates) {
    switch (difficulty) {
      case AiDifficulty.easy:
        // 가장 짧은 단어 수 우선 선택
        candidates.sort((a, b) => a.usedHandTiles.length.compareTo(b.usedHandTiles.length));
        return candidates.first;

      case AiDifficulty.medium:
        // 첫 번째 탐색된 일반적인 수 선택
        return candidates.first;

      case AiDifficulty.hard:
        // 손패 타일을 가장 많이 소비하는 수 선택 (손패 털어내기 최적화)
        candidates.sort((a, b) => b.usedHandTiles.length.compareTo(a.usedHandTiles.length));
        return candidates.first;

      case AiDifficulty.veryHard:
        // 획득 점수가 가장 높은 수 선택 (점수 극대화)
        candidates.sort((a, b) => b.totalScore.compareTo(a.totalScore));
        return candidates.first;
    }
  }

  AiTurnResult _drawTileAndPass(TileDeckManager deckManager) {
    Tile? drawnTile = deckManager.drawConsonant();
    drawnTile ??= deckManager.drawVowel();

    if (drawnTile != null) {
      aiHand.add(drawnTile);
      return AiTurnResult(scoreGained: 0, message: "AI가 조합할 단어가 없어 타일 1개를 뽑았습니다.");
    } else {
      return AiTurnResult(scoreGained: 0, message: "AI가 턴을 패스했습니다.");
    }
  }

  List<List<Tile>> _getPermutations(List<Tile> list, int length) {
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
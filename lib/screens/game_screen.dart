import 'dart:math';
import 'package:flutter/material.dart';
import '../models/tile.dart';
import '../models/ai_difficulty.dart';
import '../services/tile_deck_manager.dart';
import '../services/board_engine.dart';
import '../services/score_calculator.dart';
import '../services/hint_service.dart';
import '../services/ai_opponent_service.dart';
import '../widgets/board_widget.dart';
import '../widgets/hand_widget.dart';
import '../widgets/action_buttons_widget.dart';
import '../services/score_manager.dart';
import '../services/vibration_service.dart';
import '../services/settings_manager.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/dictionary_dialog.dart';
import '../theme/game_palette.dart';

enum _GameOverChoice { increaseDifficulty, addOpponent, retry, home }

enum _GameMenuAction { rules, dictionary, settings, newGame }

class GameScreen extends StatefulWidget {
  final int aiCount;
  final AiDifficulty difficulty;

  const GameScreen({
    super.key,
    this.aiCount = 1,
    this.difficulty = AiDifficulty.medium,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final TileDeckManager _deckManager = TileDeckManager();
  final BoardEngine _boardEngine = BoardEngine();

  List<AiOpponentService> _aiOpponents = [];
  List<int> _aiScores = [];

  List<Tile> _myHand = [];
  List<Tile> _handSnapshot = [];
  final List<Tile> _selectedTilesOrder = [];

  static const int maxHandSize = 15;
  int _discardRemaining = 2;
  int _hintRemaining = 3;

  bool _isPlayerTurn = true;
  bool _isAiThinking = false;
  int _playerScore = 0;

  String _statusMessage = "게임이 시작되었습니다. 당신의 턴입니다!";
  bool _isSubmitting = false;
  int _gameNumber = 0;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  bool get _hasUnsubmittedTurnChanges =>
      _boardEngine.hasUnpackedThisTurn ||
      _boardEngine.workingPool.isNotEmpty ||
      _myHand.length != _handSnapshot.length;

  Future<bool> _showConfirmationDialog({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final isHighContrast = SettingsManager.instance.isHighContrast;
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                style: TextButton.styleFrom(
                  minimumSize: const Size(88, 52),
                ),
                child: const Text("취소"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isHighContrast ? Colors.black : GamePalette.felt,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(88, 52),
                ),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _confirmNewGame() async {
    VibrationService.light();
    final confirmed = await _showConfirmationDialog(
      title: "새 게임을 시작할까요?",
      message: "현재 점수와 진행 상황이 사라집니다.",
      confirmLabel: "새 게임 시작",
    );
    if (!mounted || !confirmed) return;
    _startNewGame();
  }

  void _startNewGame() {
    _gameNumber++;
    _deckManager.resetAndShuffle();
    _boardEngine.setBoardGroups([]);
    _boardEngine.workingPool.clear();

    _aiOpponents = List.generate(
      widget.aiCount,
      (_) => AiOpponentService(difficulty: widget.difficulty),
    );
    _aiScores = List.filled(widget.aiCount, 0);

    for (var ai in _aiOpponents) {
      ai.initHand(_deckManager);
    }

    setState(() {
      _myHand = _deckManager.drawInitialHand();
      _selectedTilesOrder.clear();
      _playerScore = 0;
      _isPlayerTurn = true;
      _isAiThinking = false;
      _discardRemaining = 2;
      _hintRemaining = 3;
      _statusMessage =
          "게임 시작! 난이도 [${widget.difficulty.label}] - 플레이어의 첫 턴입니다.";
      _saveTurnSnapshot();
    });
  }

  void _saveTurnSnapshot() {
    _boardEngine.saveSnapshot();
    _handSnapshot = _myHand.map((tile) => tile.copyWith()).toList();
    _selectedTilesOrder.clear();
  }

  bool _checkGameOver() {
    if (_myHand.isEmpty) {
      _showGameOverDialog("🎉 축하합니다! 승리!", "손패의 모든 타일을 내려놓아 승리하셨습니다!");
      return true;
    }

    for (int i = 0; i < widget.aiCount; i++) {
      if (_aiOpponents[i].aiHand.isEmpty) {
        String aiName = widget.aiCount > 1 ? "AI ${i + 1}" : "AI";
        _showGameOverDialog(
            "🤖 $aiName 승리!", "$aiName가 손패의 모든 타일을 먼저 내려놓았습니다.");
        return true;
      }
    }

    if (_deckManager.remainingConsonants == 0 &&
        _deckManager.remainingVowels == 0) {
      int maxAiScore = _aiScores.reduce((a, b) => a > b ? a : b);
      if (_playerScore > maxAiScore) {
        _showGameOverDialog(
            "🎉 점수 승리!", "남은 타일이 없어 게임이 종료되었습니다.\n최종 최고 점수로 승리하셨습니다!");
      } else if (_playerScore < maxAiScore) {
        _showGameOverDialog(
            "🤖 AI 승리!", "남은 타일이 없어 게임이 종료되었습니다.\nAI가 더 높은 점수를 획득했습니다.");
      } else {
        _showGameOverDialog("🤝 무승부!", "남은 타일이 없어 게임이 종료되었습니다.\n양쪽 점수가 동일합니다!");
      }
      return true;
    }
    return false;
  }

  void _showGameOverDialog(String title, String message) async {
    VibrationService.heavy();
    final previousHighScore =
        await ScoreManager.getHighScore(widget.difficulty);
    final previousStarCount = ScoreManager.getStarCount(previousHighScore);
    bool isNewHighScore =
        await ScoreManager.saveScore(widget.difficulty, _playerScore);
    final currentStarCount = ScoreManager.getStarCount(_playerScore);
    final newlyEarnedStarCount = currentStarCount - previousStarCount;
    String starsDisplay = ScoreManager.getStarsDisplay(_playerScore);
    final nextDifficultyIndex =
        AiDifficulty.values.indexOf(widget.difficulty) + 1;
    final nextDifficulty = nextDifficultyIndex < AiDifficulty.values.length
        ? AiDifficulty.values[nextDifficultyIndex]
        : null;

    if (!mounted) return;

    final choice = await showDialog<_GameOverChoice>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Column(
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
            if (isNewHighScore)
              const Padding(
                padding: EdgeInsets.only(top: 6.0),
                child: Text("🎉 최고 점수 경신!",
                    style: TextStyle(
                        color: Colors.amber,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 16),
              if (newlyEarnedStarCount > 0) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade700, width: 2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        previousStarCount == 0
                            ? "첫 별을 획득했어요!"
                            : "새 별 $newlyEarnedStarCount개를 획득했어요!",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "이번 점수: $_playerScore점  $starsDisplay",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: GamePalette.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("획득 보상: ",
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold)),
                        Text(starsDisplay,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Text("👤 나: $_playerScore점",
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: GamePalette.felt)),
                          const SizedBox(width: 12),
                          ...List.generate(widget.aiCount, (i) {
                            String aiName =
                                widget.aiCount > 1 ? "AI ${i + 1}" : "AI";
                            return Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: Text("🤖 $aiName: ${_aiScores[i]}점",
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: GamePalette.ink)),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (nextDifficulty != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(
                      dialogContext,
                      _GameOverChoice.increaseDifficulty,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GamePalette.felt,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 56),
                    ),
                    child: Text("${nextDifficulty.label} 난이도로 재도전"),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (widget.aiCount < 4) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(
                      dialogContext,
                      _GameOverChoice.addOpponent,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    child: Text("상대 AI ${widget.aiCount + 1}명으로 재도전"),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    _GameOverChoice.retry,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 56),
                  ),
                  child: const Text("현재 조건으로 다시 하기"),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    _GameOverChoice.home,
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 56),
                  ),
                  child: const Text("처음 화면으로"),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == _GameOverChoice.home) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final difficulty = choice == _GameOverChoice.increaseDifficulty
        ? nextDifficulty!
        : widget.difficulty;
    final aiCount = choice == _GameOverChoice.addOpponent
        ? widget.aiCount + 1
        : widget.aiCount;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => GameScreen(
          aiCount: aiCount,
          difficulty: difficulty,
        ),
      ),
    );
  }

  void _undoTurn() {
    VibrationService.light();
    if (!_isPlayerTurn || _isAiThinking) return;

    bool restored = _boardEngine.restoreSnapshot();
    if (restored) {
      setState(() {
        _myHand = _handSnapshot.map((tile) => tile.copyWith()).toList();
        for (var t in _myHand) {
          t.isSelected = false;
        }
        for (var t in _boardEngine.workingPool) {
          t.isSelected = false;
        }
        _selectedTilesOrder.clear();
        _statusMessage = "🔄 턴 시작 상태로 완벽히 원복되었습니다.";
      });
    }
  }

  void _unpackGroup(int index) {
    VibrationService.medium();
    if (!_isPlayerTurn || _isAiThinking) return;

    setState(() {
      _boardEngine.unpackGroup(index);
      _statusMessage = "✂️ 단어가 해체되어 임시 작업대로 이동했습니다. (성공 시 쪼개기 보너스 +5점!)";
    });
  }

  void _unpackAllGroups() {
    if (!_isPlayerTurn || _isAiThinking) return;

    setState(() {
      _boardEngine.unpackAllGroups();
      _statusMessage = "✂️ 바닥의 모든 단어가 해체되었습니다. (성공 시 쪼개기 보너스 +5점!)";
    });
  }

  void _toggleTileSelection(Tile tile) {
    VibrationService.light();
    if (!_isPlayerTurn || _isAiThinking) return;

    setState(() {
      if (_selectedTilesOrder.contains(tile)) {
        _selectedTilesOrder.remove(tile);
        tile.isSelected = false;
      } else {
        _selectedTilesOrder.add(tile);
        tile.isSelected = true;

        if (_selectedTilesOrder.length >= 3) {
          _statusMessage =
              "📌 ${_selectedTilesOrder.length}개 선택됨 (패 버리기는 최대 3개까지만 가능합니다)";
        }
      }
    });
  }

  void _placeWordOnBoard() {
    VibrationService.medium();
    if (!_isPlayerTurn || _isAiThinking) return;

    if (_selectedTilesOrder.isEmpty) {
      setState(() {
        _statusMessage = "⚠️ 손패나 임시 작업대에서 타일을 순서대로 선택해 주세요.";
      });
      return;
    }

    setState(() {
      Set<String> selectedIds = _selectedTilesOrder.map((t) => t.id).toSet();

      _myHand.removeWhere((t) => selectedIds.contains(t.id));
      _boardEngine.workingPool.removeWhere((t) => selectedIds.contains(t.id));

      List<Tile> newGroup = _selectedTilesOrder
          .map((t) => t.copyWith(isSelected: false))
          .toList();

      List<List<Tile>> currentBoard = List.from(_boardEngine.boardGroups);
      currentBoard.add(newGroup);
      _boardEngine.setBoardGroups(currentBoard);

      _selectedTilesOrder.clear();
      _statusMessage = "바닥에 타일을 놓았습니다. 임시 작업대에 남은 타일이 없도록 모두 완료해 주세요.";
    });
  }

  void _triggerAiTurns() async {
    // 기다리는 동안 화면을 나가거나 새 게임을 시작하면 이 차례는 버립니다.
    final gameNumber = _gameNumber;
    bool isStale() => !mounted || gameNumber != _gameNumber;

    setState(() {
      _isPlayerTurn = false;
      _isAiThinking = true;
    });

    for (int i = 0; i < widget.aiCount; i++) {
      String aiLabel = widget.aiCount > 1 ? "AI ${i + 1}" : "AI";

      setState(() {
        _statusMessage = "🤖 $aiLabel가 단어를 연산 중입니다...";
      });

      await Future.delayed(const Duration(milliseconds: 100));
      if (isStale()) return;

      AiTurnResult result = await _aiOpponents[i].playTurn(
        deckManager: _deckManager,
        boardEngine: _boardEngine,
      );

      if (isStale()) return;

      setState(() {
        _aiScores[i] += result.scoreGained;
        _statusMessage = result.message.replaceAll("AI가", "$aiLabel가");
      });

      if (_checkGameOver()) return;

      await Future.delayed(const Duration(milliseconds: 50));
      if (isStale()) return;
    }

    setState(() {
      _isAiThinking = false;
      _isPlayerTurn = true;
      _statusMessage += "\n👉 이제 당신의 턴입니다!";
      _saveTurnSnapshot();
    });

    _checkGameOver();
  }

  void _submitTurn() async {
    VibrationService.medium();
    if (!_isPlayerTurn || _isAiThinking || _isSubmitting) return;
    _isSubmitting = true;

    try {
      // 1. 임시 작업대에 타일이 남은 경우
      if (_boardEngine.workingPool.isNotEmpty) {
        _showWarningDialog(
          title: "임시 작업대 타일 미완성",
          message:
              "임시 작업대에 남은 타일이 ${_boardEngine.workingPool.length}개 있습니다!\n모두 단어로 완성하거나 [원복] 버튼을 눌러주세요.",
          icon: Icons.pending_actions_rounded,
          iconColor: Colors.orange,
        );
        return;
      }

      Set<String> currentHandTileIds = _myHand.map((t) => t.id).toSet();
      Set<String> newlyPlacedHandTileIds = _handSnapshot
          .map((t) => t.id)
          .where((id) => !currentHandTileIds.contains(id))
          .toSet();

      // 2. 내 손패 타일을 사용하지 않은 경우
      if (newlyPlacedHandTileIds.isEmpty) {
        _showWarningDialog(
          title: "손패 타일 미사용",
          message:
              "이번 턴에 내 손패에서 내려놓은 타일이 없습니다.\n손패 타일을 최소 1개 이상 사용하거나 패를 1개 뽑아주세요!",
          icon: Icons.pan_tool_outlined,
          iconColor: Colors.orange,
        );
        return;
      }

      // 3. 단어 규칙 검증 (2글자 미만 / 사전에 없는 단어)
      final invalidWord = _boardEngine.findInvalidWord();

      if (invalidWord != null) {
        final displayWord = invalidWord.isEmpty ? "선택한 단어" : "‘$invalidWord’";
        final isTooShort = invalidWord.length < 2;
        _showWarningDialog(
          title: isTooShort ? "단어가 너무 짧아요" : "사전에 없는 단어예요",
          message: isTooShort
              ? "$displayWord는 2글자 이상이어야 합니다. 타일을 더 놓거나 [원복]을 눌러주세요."
              : "$displayWord를 국어사전에서 찾을 수 없습니다. 타일 순서를 확인해 수정하거나 [원복]을 눌러주세요.",
          icon: Icons.error_outline_rounded,
          iconColor: GamePalette.accent,
        );
        return;
      }

      // 점수 계산 및 정상 턴 종료 처리...
      int wordScore = 0;
      for (var group in _boardEngine.boardGroups) {
        bool hasNewTile =
            group.any((tile) => newlyPlacedHandTileIds.contains(tile.id));
        if (hasNewTile) {
          String word = BoardEngine.assembleWord(group);
          wordScore += ScoreCalculator.calculateWordScore(word);
        }
      }

      int unpackBonus = _boardEngine.hasUnpackedThisTurn ? 5 : 0;
      int totalTurnScore = wordScore + unpackBonus;

      setState(() {
        _playerScore += totalTurnScore;
        _saveTurnSnapshot();
      });

      if (!_checkGameOver()) {
        _triggerAiTurns();
      }
    } finally {
      _isSubmitting = false;
    }
  }

  void _drawConsonantAndEndTurn() async {
    await _drawTileAndEndTurn(TileType.consonant);
  }

  void _drawVowelAndEndTurn() async {
    await _drawTileAndEndTurn(TileType.vowel);
  }

  Future<void> _drawTileAndEndTurn(TileType type) async {
    VibrationService.light();
    if (!_isPlayerTurn || _isAiThinking) return;

    if (_myHand.length >= maxHandSize) {
      setState(() {
        _statusMessage = "⚠️ 손패가 가득 찼습니다. 단어를 내려놓으세요!";
      });
      return;
    }

    final remainingTiles = type == TileType.consonant
        ? _deckManager.remainingConsonants
        : _deckManager.remainingVowels;
    if (remainingTiles == 0) {
      if (!_checkGameOver()) {
        setState(() {
          _statusMessage = type == TileType.consonant
              ? "⚠️ 남은 자음 타일이 없습니다."
              : "⚠️ 남은 모음 타일이 없습니다.";
        });
      }
      return;
    }

    if (_hasUnsubmittedTurnChanges) {
      final confirmed = await _showConfirmationDialog(
        title: "진행 중인 변경을 취소할까요?",
        message: "지금 타일을 뽑으면 이번 턴에 바닥에 놓은 내용이 취소되고 턴이 끝납니다.",
        confirmLabel: "취소하고 뽑기",
      );
      if (!mounted || !confirmed) return;
    }

    _boardEngine.restoreSnapshot();
    _myHand = _handSnapshot.map((tile) => tile.copyWith()).toList();
    for (var t in _myHand) {
      t.isSelected = false;
    }
    _selectedTilesOrder.clear();

    Tile? newTile = type == TileType.consonant
        ? _deckManager.drawConsonant()
        : _deckManager.drawVowel();
    if (newTile != null) {
      _myHand.add(newTile);
      _triggerAiTurns();
    } else {
      if (!_checkGameOver()) {
        setState(() {
          _statusMessage = type == TileType.consonant
              ? "⚠️ 남은 자음 타일이 없습니다."
              : "⚠️ 남은 모음 타일이 없습니다.";
        });
      }
    }
  }

  void _discardSelectedTiles() {
    VibrationService.medium();
    if (!_isPlayerTurn || _isAiThinking) return;

    int count = _selectedTilesOrder.length;
    if (count == 0) {
      setState(() {
        _statusMessage = "⚠️ 버릴 패를 선택해 주세요.";
      });
      return;
    }

    if (_discardRemaining <= 0) {
      setState(() {
        _statusMessage = "⚠️ 패 버리기는 게임당 최대 2회까지만 가능합니다.";
      });
      return;
    }

    if (count > 3) {
      setState(() {
        _statusMessage = "⚠️ 패는 한 번에 최대 3개까지만 버릴 수 있습니다! (현재 $count개 선택됨)";
      });
      return;
    }

    if (_hasUnsubmittedTurnChanges) {
      setState(() {
        _statusMessage = "⚠️ 바닥을 바꾼 상태에서는 패를 버릴 수 없습니다. [원복]을 누른 뒤 버려 주세요.";
      });
      return;
    }

    setState(() {
      List<TileType> typesToDraw = [];
      for (var tile in _selectedTilesOrder) {
        typesToDraw.add(tile.type);
        _myHand.removeWhere((t) => t.id == tile.id);
      }

      for (var type in typesToDraw) {
        Tile? newTile = (type == TileType.consonant)
            ? _deckManager.drawConsonant()
            : _deckManager.drawVowel();
        if (newTile != null) _myHand.add(newTile);
      }

      _selectedTilesOrder.clear();
      _discardRemaining--;
    });

    _triggerAiTurns();
  }

  void _getAIHint() async {
    VibrationService.light();
    if (!_isPlayerTurn || _isAiThinking) return;

    if (_hintRemaining <= 0) {
      setState(() {
        _statusMessage = "⚠️ 힌트는 한 게임당 최대 3회까지만 사용할 수 있습니다.";
      });
      return;
    }

    _boardEngine.restoreSnapshot();
    _myHand = _handSnapshot.map((t) => t.copyWith()).toList();
    _selectedTilesOrder.clear();

    setState(() {
      _statusMessage = "🔍 힌트 AI가 순서에 맞춰 최적 단어를 조합 중입니다...";
    });

    HintResult? hint = await HintService.findComprehensiveHint(
      myHand: _myHand,
      workingPool: _boardEngine.workingPool,
      boardGroups: _boardEngine.boardGroups,
    );

    if (hint == null) {
      setState(() {
        _statusMessage =
            "💡 현재 상태에서는 남는 타일 없이 완성할 수 있는 단어가 없습니다. 패를 버리거나 1개 뽑아보세요!";
      });
      return;
    }

    setState(() {
      _hintRemaining--;

      // 1. 쪼개기가 필요한 경우 바닥 단어 자동 해체
      if (hint.unpackGroupIndex != null) {
        _boardEngine.unpackGroup(hint.unpackGroupIndex!);
      }

      // 2. 기존 선택 상태 초기화
      for (var t in _myHand) {
        t.isSelected = false;
      }
      for (var t in _boardEngine.workingPool) {
        t.isSelected = false;
      }
      _selectedTilesOrder.clear();

      // 💡 3. hint.matchedTiles의 단어 타일 순서 그대로 찾아 선택번호 부여
      List<Tile> allAvailable = [..._myHand, ..._boardEngine.workingPool];
      for (var hintTile in hint.matchedTiles) {
        int foundIndex = allAvailable.indexWhere((t) => t.id == hintTile.id);
        if (foundIndex != -1) {
          Tile targetTile = allAvailable[foundIndex];
          targetTile.isSelected = true;
          _selectedTilesOrder.add(targetTile);
        }
      }

      // 4. 안내 메시지 표시
      if (hint.unpackGroupIndex != null) {
        if (hint.additionalWords != null && hint.additionalWords!.isNotEmpty) {
          String addStr = hint.additionalWords!.join("', '");
          _statusMessage =
              "💡 [쪼개기 힌트] '${hint.unpackedWord}'을(를) 해체했습니다!\n선택된 순서대로 '${hint.word}'를 만드시고, 남은 타일로 '$addStr'도 완성해 보세요!";
        } else {
          _statusMessage =
              "💡 [쪼개기 힌트] '${hint.unpackedWord}'을(를) 해체했습니다!\n선택된 순서대로 '${hint.word}'를 만들면 작업대가 깨끗해집니다. [바닥에 놓기]를 누르세요!";
        }
      } else {
        _statusMessage =
            "💡 힌트 추천: '${hint.word}' (선택된 1,2,3번 순서 그대로 '바닥에 놓기'를 누르세요!)";
      }
    });
  }

  /// 💡 난이도 안내창 스타일의 공통 경고 팝업
  void _showWarningDialog({
    required String title,
    required String message,
    IconData icon = Icons.warning_amber_rounded,
    Color iconColor = Colors.orange,
  }) {
    VibrationService.warning();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: 8),
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Text(
          message,
          style:
              const TextStyle(fontSize: 16, color: Colors.black87, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: GamePalette.felt,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("확인",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  /// 💡 설정 팝업창 열기 및 화면 즉시 갱신
  void _openSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => SettingsDialog(
        onSettingsChanged: () {
          setState(() {}); // 💡 설정 바뀔 때마다 게임 화면 즉시 재렌더링
        },
      ),
    ).then((_) {
      setState(() {}); // 💡 팝업 닫힐 때 최종 반영
    });
  }

  void _openGameRules() {
    showDialog(
      context: context,
      builder: (context) => const HowToPlayDialog(),
    );
  }

  void _openDictionary() {
    showDialog(
      context: context,
      builder: (context) => const DictionaryDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isInteractive = _isPlayerTurn && !_isAiThinking;
    final isHighContrast = SettingsManager.instance.isHighContrast;
    final isCompactLayout = MediaQuery.sizeOf(context).width < 520;
    final scoreBoard = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isHighContrast ? Colors.black : GamePalette.canvas,
        border: Border(
          bottom: BorderSide(
            color: isHighContrast ? Colors.black : GamePalette.line,
            width: isHighContrast ? 2 : 1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildScorePill(
              label: "나",
              score: _playerScore,
              color: isHighContrast
                  ? const Color(0xFFFFEB00)
                  : GamePalette.playerTurn,
              foreground: Colors.black,
            ),
            const SizedBox(width: 8),
            ...List.generate(widget.aiCount, (i) {
              String aiLabel = widget.aiCount > 1 ? "AI ${i + 1}" : "AI";
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildScorePill(
                  label: aiLabel,
                  score: _aiScores[i],
                  color: isHighContrast ? Colors.white : GamePalette.aiTurn,
                  foreground: Colors.black,
                ),
              );
            }),
          ],
        ),
      ),
    );
    final board = BoardWidget(
      boardGroups: _boardEngine.boardGroups,
      workingPool: _boardEngine.workingPool,
      selectedTilesOrder: _selectedTilesOrder,
      remainingConsonants: _deckManager.remainingConsonants,
      remainingVowels: _deckManager.remainingVowels,
      onUnpackGroup: _unpackGroup,
      onUnpackAllGroups: _unpackAllGroups,
      onTogglePoolTileSelection: _toggleTileSelection,
    );
    final isStatusWarning = _statusMessage.startsWith("⚠️");
    final statusTextColor = isHighContrast
        ? (_isAiThinking ? Colors.white : Colors.black)
        : (isStatusWarning
            ? GamePalette.accent
            : (_isAiThinking ? GamePalette.hint : GamePalette.ink));
    final statusMessage = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      decoration: BoxDecoration(
        color: isHighContrast
            ? (_isAiThinking
                ? Colors.black
                : (_isPlayerTurn ? const Color(0xFFFFEB00) : Colors.white))
            : GamePalette.surfaceAlt,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: isHighContrast ? Colors.black : GamePalette.line,
            width: isHighContrast ? 2 : 1,
          ),
        ),
      ),
      child: Text(
        _statusMessage,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: statusTextColor,
        ),
        textAlign: TextAlign.center,
      ),
    );
    final hand = HandWidget(
      myHand: _myHand,
      selectedTilesOrder: _selectedTilesOrder,
      maxHandSize: maxHandSize,
      isInteractive: isInteractive,
      onPlaceWordOnBoard: _placeWordOnBoard,
      onToggleTileSelection: _toggleTileSelection,
    );
    final actionButtons = ActionButtonsWidget(
      isInteractive: isInteractive,
      isAdminMode: false,
      discardRemaining: _discardRemaining,
      hintRemaining: _hintRemaining,
      onDrawConsonant: _drawConsonantAndEndTurn,
      onDrawVowel: _drawVowelAndEndTurn,
      onDiscardSelected: _discardSelectedTiles,
      onGetHint: _getAIHint,
      onUndo: _undoTurn,
      onSubmitTurn: _submitTurn,
    );

    return Scaffold(
      backgroundColor: isHighContrast ? Colors.white : GamePalette.canvas,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "글자모아",
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            Text(
              "나 vs AI ${widget.aiCount}명",
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: isHighContrast ? Colors.black : GamePalette.felt,
        foregroundColor: Colors.white,
        actions: [
          if (isCompactLayout)
            PopupMenuButton<_GameMenuAction>(
              tooltip: "게임 메뉴",
              onSelected: (action) {
                switch (action) {
                  case _GameMenuAction.rules:
                    _openGameRules();
                  case _GameMenuAction.dictionary:
                    _openDictionary();
                  case _GameMenuAction.settings:
                    _openSettingsDialog();
                  case _GameMenuAction.newGame:
                    _confirmNewGame();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _GameMenuAction.rules,
                  child: ListTile(
                    leading: Icon(Icons.help_outline),
                    title: Text("게임 규칙"),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ),
                PopupMenuItem(
                  value: _GameMenuAction.dictionary,
                  child: ListTile(
                    leading: Icon(Icons.menu_book_outlined),
                    title: Text("사전 검색"),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ),
                PopupMenuItem(
                  value: _GameMenuAction.settings,
                  child: ListTile(
                    leading: Icon(Icons.settings_outlined),
                    title: Text("접근성 설정"),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ),
                PopupMenuItem(
                  value: _GameMenuAction.newGame,
                  child: ListTile(
                    leading: Icon(Icons.refresh),
                    title: Text("새 게임"),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ),
              ],
            )
          else ...[
            IconButton(
              icon: const Icon(Icons.help_outline),
              onPressed: _openGameRules,
              tooltip: "게임 규칙 보기",
            ),
            IconButton(
              icon: const Icon(Icons.menu_book_outlined),
              onPressed: _openDictionary,
              tooltip: "사전 검색",
            ),
            // 💡 톱니바퀴 설정 버튼 추가
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: _openSettingsDialog,
              tooltip: "설정",
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _confirmNewGame,
              tooltip: "현재 게임을 끝내고 새 게임 시작",
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWideLandscape = constraints.maxWidth >= 700 &&
                constraints.maxWidth > constraints.maxHeight;
            if (isWideLandscape) {
              return Row(
                children: [
                  Expanded(flex: 6, child: board),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        scoreBoard,
                        statusMessage,
                        Expanded(child: hand),
                        actionButtons,
                      ],
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                scoreBoard,
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, area) => Column(
                      children: [
                        Expanded(child: board),
                        statusMessage,
                        // 손패는 모두 보일 만큼 쓰되, 단어판 자리는 남겨 둡니다.
                        SizedBox(
                          height: min(
                            HandWidget.heightFor(
                                _myHand.length, area.maxWidth),
                            area.maxHeight * 0.45,
                          ),
                          child: hand,
                        ),
                      ],
                    ),
                  ),
                ),
                actionButtons,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildScorePill({
    required String label,
    required int score,
    required Color color,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: Text(
        "$label  $score점",
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: foreground,
        ),
      ),
    );
  }
}

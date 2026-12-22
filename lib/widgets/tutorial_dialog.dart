import 'package:flutter/material.dart';
import '../models/tile.dart';
import '../services/settings_manager.dart';
import '../utils/hangul_assembler.dart';
import '../theme/game_palette.dart';

class TutorialDialog extends StatefulWidget {
  const TutorialDialog({super.key});

  @override
  State<TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<TutorialDialog> {
  static const List<String> _letters = ['ㄱ', 'ㅏ', 'ㄱ', 'ㅜ'];
  static const List<TileType> _types = [
    TileType.consonant,
    TileType.vowel,
    TileType.consonant,
    TileType.vowel,
  ];

  final List<int> _selectedIndices = [];
  bool _isPlaced = false;
  bool _isComplete = false;
  String _feedback = "ㄱ → ㅏ → ㄱ → ㅜ 순서로 눌러 ‘가구’를 만들어 보세요.";

  String get _assembledWord => HangulAssembler.assemble(
        _selectedIndices.map((index) => _letters[index]).toList(),
      );

  void _toggleTile(int index) {
    if (_isPlaced) return;

    setState(() {
      final selectedPosition = _selectedIndices.indexOf(index);
      if (selectedPosition >= 0) {
        _selectedIndices.removeRange(
          selectedPosition,
          _selectedIndices.length,
        );
        _feedback = "타일 순서를 고쳤어요. 이어서 타일을 선택해 보세요.";
        return;
      }

      if (_selectedIndices.length >= _letters.length) return;
      _selectedIndices.add(index);

      if (_selectedIndices.length == _letters.length) {
        _feedback = _assembledWord == "가구"
            ? "잘하셨어요! 이제 [바닥에 놓기]를 눌러 보세요."
            : "순서를 다시 살펴보세요. 선택한 타일을 누르면 그 타일부터 고칠 수 있어요.";
      } else {
        _feedback = "좋아요! 다음 타일을 이어서 눌러 보세요.";
      }
    });
  }

  void _placeWord() {
    if (_assembledWord != "가구") return;
    setState(() {
      _isPlaced = true;
      _feedback = "단어를 바닥에 놓았어요. [턴 완료]를 눌러 연습을 마쳐 보세요.";
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;
    final canPlaceWord =
        _selectedIndices.length == _letters.length && _assembledWord == "가구";

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.school_outlined,
                      color: GamePalette.felt, size: 28),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      "따라 하기 연습",
                      style: TextStyle(
                        color: GamePalette.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: "연습 닫기",
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _isComplete
                    ? "첫 단어를 완성했어요!"
                    : _isPlaced
                        ? "3단계: 턴을 마쳐요"
                        : canPlaceWord
                            ? "2단계: 단어를 바닥에 놓아요"
                            : "1단계: 타일을 순서대로 눌러요",
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: settings.isHighContrast
                      ? const Color(0xFFFFEB00)
                      : GamePalette.playerTurn,
                  border: Border.all(
                    color: settings.isHighContrast
                        ? Colors.black
                        : GamePalette.accent,
                    width: settings.isHighContrast ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _feedback,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_letters.length, (index) {
                  final selectionOrder = _selectedIndices.indexOf(index);
                  final isSelected = selectionOrder >= 0;
                  final isConsonant = _types[index] == TileType.consonant;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Semantics(
                      button: !_isPlaced,
                      selected: isSelected,
                      label:
                          "${isConsonant ? '자음' : '모음'} ${_letters[index]} 타일${isSelected ? ', ${selectionOrder + 1}번째 선택' : ''}",
                      child: GestureDetector(
                        onTap: _isPlaced ? null : () => _toggleTile(index),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 58,
                              height: 72,
                              decoration: BoxDecoration(
                                color: isConsonant
                                    ? settings.consonantBgColor
                                    : settings.vowelBgColor,
                                borderRadius: BorderRadius.circular(8),
                                border: settings.getTileBorder(isSelected),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _letters[index],
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: isConsonant
                                      ? settings.consonantTextColor
                                      : settings.vowelTextColor,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Positioned(
                                top: -8,
                                right: -6,
                                child: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: settings.isHighContrast
                                      ? const Color(0xFFFF0055)
                                      : GamePalette.felt,
                                  child: Text(
                                    "${selectionOrder + 1}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isPlaced
                      ? GamePalette.playerTurn
                      : GamePalette.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isPlaced ? GamePalette.felt : GamePalette.line,
                  ),
                ),
                child: Text(
                  _isComplete
                      ? "연습 완료"
                      : _isPlaced
                          ? _assembledWord
                          : _selectedIndices.isEmpty
                              ? "여기에 만든 단어가 보여요"
                              : _assembledWord,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: settings.isHighContrast
                        ? Colors.black
                        : GamePalette.ink,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_isComplete)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                      backgroundColor: GamePalette.felt,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("닫기"),
                  ),
                )
              else if (_isPlaced)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => setState(() {
                      _isComplete = true;
                      _feedback = "타일 선택, 바닥 등록, 턴 완료를 모두 해냈어요.";
                    }),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                      backgroundColor: GamePalette.felt,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("턴 완료"),
                  ),
                )
              else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: canPlaceWord ? _placeWord : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                      backgroundColor: GamePalette.felt,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("바닥에 놓기"),
                  ),
                ),
                if (_selectedIndices.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => setState(() {
                      _selectedIndices.clear();
                      _feedback = "ㄱ → ㅏ → ㄱ → ㅜ 순서로 눌러 ‘가구’를 만들어 보세요.";
                    }),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    child: const Text("처음부터 다시 선택"),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

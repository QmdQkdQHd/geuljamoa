import 'package:flutter/material.dart';
import '../models/tile.dart';
import '../services/board_engine.dart';
import '../services/settings_manager.dart';
import '../theme/game_palette.dart';

class BoardWidget extends StatelessWidget {
  final List<List<Tile>> boardGroups;
  final List<Tile> workingPool;
  final List<Tile> selectedTilesOrder;
  final int remainingConsonants;
  final int remainingVowels;
  final Function(int) onUnpackGroup;
  final VoidCallback onUnpackAllGroups;
  final Function(Tile) onTogglePoolTileSelection;

  const BoardWidget({
    super.key,
    required this.boardGroups,
    required this.workingPool,
    required this.selectedTilesOrder,
    required this.remainingConsonants,
    required this.remainingVowels,
    required this.onUnpackGroup,
    required this.onUnpackAllGroups,
    required this.onTogglePoolTileSelection,
  });

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;
    final isHighContrast = settings.isHighContrast;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactBoard =
            constraints.maxWidth < 600 || constraints.maxHeight < 420;
        final isPoolCollapsed = isCompactBoard && workingPool.isEmpty;
        // 작업대에 타일이 있으면 제목과 타일이 함께 들어갈 높이가 필요합니다.
        final isShortBoard =
            constraints.maxHeight < (workingPool.isEmpty ? 180 : 290);
        final deckBadges = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDeckBadge(
              label: "자음",
              count: remainingConsonants,
              background: settings.consonantBgColor,
              foreground: settings.consonantTextColor,
            ),
            const SizedBox(width: 8),
            _buildDeckBadge(
              label: "모음",
              count: remainingVowels,
              background: settings.vowelBgColor,
              foreground: settings.vowelTextColor,
            ),
          ],
        );
        double tileWidth = ((constraints.maxWidth - 48) / 8).clamp(48.0, 56.0);
        double tileHeight = tileWidth * (isCompactBoard ? 1.02 : 1.18);

        return Container(
          color: isHighContrast ? Colors.white : GamePalette.felt,
          padding: EdgeInsets.all(isCompactBoard ? 8 : 14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!isHighContrast)
                const IgnorePointer(
                  child: CustomPaint(painter: _FeltTexturePainter()),
                ),
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Icon(
                                Icons.grid_view_rounded,
                                color: isHighContrast
                                    ? Colors.black
                                    : Colors.white,
                                size: isCompactBoard ? 18 : 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "단어판",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: isCompactBoard ? 16 : 18,
                                  color: isHighContrast
                                      ? Colors.black
                                      : Colors.white,
                                ),
                              ),
                              if (isCompactBoard) ...[
                                const SizedBox(width: 10),
                                deckBadges,
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (boardGroups.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: onUnpackAllGroups,
                          icon: Icon(
                            Icons.content_cut,
                            size: 14,
                            color: isHighContrast ? Colors.black : Colors.white,
                          ),
                          label: Text(
                            "전체 해체",
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  isHighContrast ? Colors.black : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            foregroundColor:
                                isHighContrast ? Colors.black : Colors.white,
                            side: BorderSide(
                              color: isHighContrast
                                  ? Colors.black
                                  : Colors.white70,
                              width: isHighContrast ? 2 : 1,
                            ),
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                    ],
                  ),
                  if (!isCompactBoard)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Align(
                          alignment: Alignment.centerLeft, child: deckBadges),
                    ),
                  SizedBox(height: isCompactBoard ? 4 : 10),

                  // 바닥 단어목록 영역
                  Expanded(
                    flex: isCompactBoard ? 3 : 3,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(isCompactBoard ? 4 : 8),
                      decoration: BoxDecoration(
                        color: isHighContrast
                            ? Colors.white
                            : GamePalette.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              isHighContrast ? Colors.black : GamePalette.line,
                          width: isHighContrast ? 2 : 1,
                        ),
                      ),
                      child: boardGroups.isEmpty
                          ? Center(
                              child: Text(
                                "단어판이 비어 있어요",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isHighContrast
                                      ? Colors.black
                                      : GamePalette.ink,
                                  fontSize: isCompactBoard ? 13 : 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children:
                                    List.generate(boardGroups.length, (index) {
                                  var group = boardGroups[index];
                                  String word = BoardEngine.assembleWord(group);

                                  return Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: GamePalette.surface,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isHighContrast
                                            ? Colors.black
                                            : GamePalette.line,
                                        width: isHighContrast ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              word,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 18,
                                                color: isHighContrast
                                                    ? Colors.black
                                                    : GamePalette.felt,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            IconButton(
                                              onPressed: () =>
                                                  onUnpackGroup(index),
                                              tooltip: "단어 해체",
                                              icon: Icon(
                                                Icons.content_cut,
                                                size: 18,
                                                color: isHighContrast
                                                    ? Colors.black
                                                    : GamePalette.accent,
                                              ),
                                              constraints: const BoxConstraints(
                                                minWidth: 48,
                                                minHeight: 48,
                                              ),
                                              padding: EdgeInsets.zero,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 4,
                                          runSpacing: 4,
                                          children: group.map((tile) {
                                            return Container(
                                              width: tileWidth,
                                              height: tileHeight,
                                              decoration: BoxDecoration(
                                                color: tile.type ==
                                                        TileType.consonant
                                                    ? settings.consonantBgColor
                                                    : settings.vowelBgColor,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: settings
                                                    .getTileBorder(false),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: 0.12),
                                                    blurRadius: 3,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: Center(
                                                child: Text(
                                                  tile.letter,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 20,
                                                    color: tile.type ==
                                                            TileType.consonant
                                                        ? settings
                                                            .consonantTextColor
                                                        : settings
                                                            .vowelTextColor,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ✂️ 임시 작업대 영역 (해체된 타일 모음)
                  // 폰에서 비어 있을 때는 제목 줄만, 단어판이 아주 낮으면 그것도 숨깁니다.
                  // (flex 0은 내용만큼의 높이)
                  if (!isShortBoard || workingPool.isNotEmpty)
                    Expanded(
                      flex: isPoolCollapsed ? 0 : 2,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: isCompactBoard ? 2 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: isHighContrast
                              ? Colors.white
                              : GamePalette.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isHighContrast
                                ? Colors.black
                                : GamePalette.line,
                            width: isHighContrast ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 자리가 모자라면 제목보다 타일을 먼저 보여줍니다.
                            if (!isShortBoard)
                              Row(
                                children: [
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    size: isCompactBoard ? 14 : 20,
                                    color: isHighContrast
                                        ? Colors.black
                                        : GamePalette.felt,
                                  ),
                                  SizedBox(width: isCompactBoard ? 4 : 8),
                                  Text(
                                    "임시 작업대",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: isCompactBoard ? 12 : 15,
                                      color: isHighContrast
                                          ? Colors.black
                                          : GamePalette.felt,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isCompactBoard ? 6 : 8,
                                      vertical: isCompactBoard ? 1 : 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isHighContrast
                                          ? Colors.white
                                          : GamePalette.playerTurn,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isHighContrast
                                            ? Colors.black
                                            : GamePalette.line,
                                      ),
                                    ),
                                    child: Text(
                                      "${workingPool.length}개",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: GamePalette.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            SizedBox(height: isCompactBoard ? 0 : 6),
                            if (!isPoolCollapsed)
                              Expanded(
                                child: workingPool.isEmpty
                                    ? Center(
                                        child: Text(
                                          "작업대가 비어 있어요",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: isHighContrast
                                                ? Colors.black
                                                : GamePalette.muted,
                                            fontSize: isCompactBoard ? 12 : 13,
                                          ),
                                        ),
                                      )
                                    : SingleChildScrollView(
                                        child: Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: workingPool.map((tile) {
                                            bool isSelected = selectedTilesOrder
                                                .contains(tile);
                                            int selectIndex = selectedTilesOrder
                                                .indexOf(tile);

                                            return GestureDetector(
                                              onTap: () =>
                                                  onTogglePoolTileSelection(
                                                      tile),
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  AnimatedContainer(
                                                    duration: const Duration(
                                                        milliseconds: 140),
                                                    width: tileWidth,
                                                    height: tileHeight,
                                                    decoration: BoxDecoration(
                                                      color: tile.type ==
                                                              TileType.consonant
                                                          ? settings
                                                              .consonantBgColor
                                                          : settings
                                                              .vowelBgColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      border: settings
                                                          .getTileBorder(
                                                              isSelected),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withValues(
                                                            alpha: isSelected
                                                                ? 0.18
                                                                : 0.12,
                                                          ),
                                                          blurRadius: isSelected
                                                              ? 5
                                                              : 3,
                                                          offset: const Offset(
                                                              0, 3),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        tile.letter,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 20,
                                                          color: tile.type ==
                                                                  TileType
                                                                      .consonant
                                                              ? settings
                                                                  .consonantTextColor
                                                              : settings
                                                                  .vowelTextColor,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (isSelected)
                                                    Positioned(
                                                      top: -4,
                                                      right: -4,
                                                      child: CircleAvatar(
                                                        radius: 8,
                                                        backgroundColor:
                                                            GamePalette.accent,
                                                        child: Text(
                                                          "${selectIndex + 1}",
                                                          style: const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeckBadge({
    required String label,
    required int count,
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: foreground.withValues(alpha: 0.2)),
      ),
      child: Text(
        "$label $count",
        style: TextStyle(
          color: foreground,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _FeltTexturePainter extends CustomPainter {
  const _FeltTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.035);
    for (var row = 10.0; row < size.height; row += 18) {
      final offset = ((row ~/ 18) % 2) * 9.0;
      for (var column = 10.0 + offset; column < size.width; column += 18) {
        canvas.drawCircle(Offset(column, row), 0.8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

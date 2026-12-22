import 'dart:math';
import 'package:flutter/material.dart';
import '../models/tile.dart';
import '../services/settings_manager.dart';
import '../theme/game_palette.dart';

class HandWidget extends StatefulWidget {
  final List<Tile> myHand;
  final List<Tile> selectedTilesOrder;
  final int maxHandSize;
  final bool isInteractive;
  final VoidCallback onPlaceWordOnBoard;
  final Function(Tile) onToggleTileSelection;

  const HandWidget({
    super.key,
    required this.myHand,
    required this.selectedTilesOrder,
    required this.maxHandSize,
    required this.isInteractive,
    required this.onPlaceWordOnBoard,
    required this.onToggleTileSelection,
  });

  static const double tileSpacing = 4;

  /// 한 줄에 7개가 들어가는 타일 너비 (최소 44, 최대 64)
  static double tileWidthFor(double width) =>
      ((width - 24 - tileSpacing * 6) / 7).clamp(44.0, 64.0).floorToDouble();

  static int rowCountFor(int tileCount, double width) {
    final perRow =
        (width - 24 + tileSpacing) ~/ (tileWidthFor(width) + tileSpacing);
    return max(1, (tileCount / perRow).ceil());
  }

  /// 타일을 줄이지 않고 모두 보여주는 데 필요한 높이 (위아래 여백, 버튼 줄, 타일)
  static double heightFor(int tileCount, double width) =>
      16 +
      48 +
      8 +
      rowCountFor(tileCount, width) *
          (tileWidthFor(width) * 1.08 + tileSpacing);

  @override
  State<HandWidget> createState() => _HandWidgetState();
}

class _HandWidgetState extends State<HandWidget> {
  static const List<String> _consonantOrder = [
    'ㄱ',
    'ㄲ',
    'ㄴ',
    'ㄷ',
    'ㄸ',
    'ㄹ',
    'ㅁ',
    'ㅂ',
    'ㅃ',
    'ㅅ',
    'ㅆ',
    'ㅇ',
    'ㅈ',
    'ㅉ',
    'ㅊ',
    'ㅋ',
    'ㅌ',
    'ㅍ',
    'ㅎ'
  ];
  static const List<String> _vowelOrder = [
    'ㅏ',
    'ㅐ',
    'ㅑ',
    'ㅒ',
    'ㅓ',
    'ㅔ',
    'ㅕ',
    'ㅖ',
    'ㅗ',
    'ㅘ',
    'ㅙ',
    'ㅚ',
    'ㅛ',
    'ㅜ',
    'ㅝ',
    'ㅞ',
    'ㅟ',
    'ㅠ',
    'ㅡ',
    'ㅢ',
    'ㅣ'
  ];

  int _getTileOrderKey(Tile tile) {
    if (tile.type == TileType.consonant) {
      int idx = _consonantOrder.indexOf(tile.letter);
      return idx != -1 ? idx : 99;
    } else {
      int idx = _vowelOrder.indexOf(tile.letter);
      return idx != -1 ? 100 + idx : 199;
    }
  }

  void _sortHand() {
    setState(() {
      widget.myHand.sort((a, b) {
        int keyA = _getTileOrderKey(a);
        int keyB = _getTileOrderKey(b);
        return keyA.compareTo(keyB);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;
    return LayoutBuilder(
      builder: (context, constraints) {
        const tileSpacing = HandWidget.tileSpacing;
        final tileWidth = HandWidget.tileWidthFor(constraints.maxWidth);
        final rows =
            HandWidget.rowCountFor(widget.myHand.length, constraints.maxWidth);

        final isCompactHand = constraints.maxWidth < 600;

        return Container(
          width: double.infinity,
          color: GamePalette.surface,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.back_hand_outlined,
                                  size: 20,
                                  color: GamePalette.felt,
                                ),
                                SizedBox(width: isCompactHand ? 4 : 6),
                                const Text(
                                  "손패",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: GamePalette.ink,
                                  ),
                                ),
                                SizedBox(width: isCompactHand ? 4 : 6),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isCompactHand ? 6 : 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GamePalette.surfaceAlt,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: GamePalette.line),
                                  ),
                                  child: Text(
                                    "${widget.myHand.length}/${widget.maxHandSize}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: GamePalette.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ))),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: widget.isInteractive ? _sortHand : null,
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactHand ? 6 : 10,
                              vertical: isCompactHand ? 4 : 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            foregroundColor: settings.isHighContrast
                                ? Colors.black
                                : GamePalette.felt,
                            side: BorderSide(
                              color: settings.isHighContrast
                                  ? Colors.black
                                  : GamePalette.felt,
                              width: settings.isHighContrast ? 2 : 1,
                            ),
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.sort),
                          label: Text(
                            "정렬",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: isCompactHand ? 14 : 13,
                              color: settings.isHighContrast
                                  ? Colors.black
                                  : GamePalette.felt,
                            ),
                          ),
                        ),
                        SizedBox(width: isCompactHand ? 6 : 8),
                        ElevatedButton.icon(
                          onPressed: widget.isInteractive
                              ? widget.onPlaceWordOnBoard
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: settings.isHighContrast
                                ? Colors.black
                                : GamePalette.felt,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactHand ? 8 : 12,
                              vertical: isCompactHand ? 4 : 8,
                            ),
                            minimumSize: const Size(48, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.add_to_photos_outlined),
                          label: Text(
                            "바닥에 놓기",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: isCompactHand ? 14 : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Expanded(
                child: widget.myHand.isEmpty
                    ? const Center(
                        child: Text("손패가 비어있습니다.",
                            style: TextStyle(color: Colors.grey)),
                      )
                    : LayoutBuilder(builder: (context, area) {
                        // 줄이 늘면 타일 높이를 줄여 스크롤 없이 모두 보여줍니다.
                        final tileHeight =
                            ((area.maxHeight - 6 + tileSpacing) / rows -
                                    tileSpacing)
                                .clamp(32.0, tileWidth * 1.08);

                        return SingleChildScrollView(
                          // 타일 모서리에 걸친 선택 번호가 잘리지 않게 둔 여백
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                          child: Wrap(
                            spacing: tileSpacing,
                            runSpacing: tileSpacing,
                            children: widget.myHand.map((tile) {
                              bool isSelected =
                                  widget.selectedTilesOrder.contains(tile);
                              int selectIndex =
                                  widget.selectedTilesOrder.indexOf(tile);

                              return GestureDetector(
                                onTap: widget.isInteractive
                                    ? () => widget.onToggleTileSelection(tile)
                                    : null,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 140),
                                      width: tileWidth,
                                      height: tileHeight,
                                      decoration: BoxDecoration(
                                        color: tile.type == TileType.consonant
                                            ? settings.consonantBgColor
                                            : settings.vowelBgColor,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            settings.getTileBorder(isSelected),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: isSelected ? 0.18 : 0.12,
                                            ),
                                            blurRadius: isSelected ? 5 : 3,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Text(
                                          tile.letter,
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: tile.type ==
                                                    TileType.consonant
                                                ? settings.consonantTextColor
                                                : settings.vowelTextColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      Positioned(
                                        top: -6,
                                        right: -6,
                                        child: CircleAvatar(
                                          radius: 10,
                                          backgroundColor: GamePalette.accent,
                                          child: Text(
                                            "${selectIndex + 1}",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      }),
              ),
            ],
          ),
        );
      },
    );
  }
}

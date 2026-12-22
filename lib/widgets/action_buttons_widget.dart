import 'package:flutter/material.dart';
import '../services/settings_manager.dart';
import '../theme/game_palette.dart';

class ActionButtonsWidget extends StatelessWidget {
  final bool isInteractive;
  final bool isAdminMode;
  final int discardRemaining;
  final int hintRemaining;
  final VoidCallback onDrawConsonant;
  final VoidCallback onDrawVowel;
  final VoidCallback onDiscardSelected;
  final VoidCallback onGetHint;
  final VoidCallback onUndo;
  final VoidCallback onSubmitTurn;

  const ActionButtonsWidget({
    super.key,
    required this.isInteractive,
    required this.isAdminMode,
    required this.discardRemaining,
    required this.hintRemaining,
    required this.onDrawConsonant,
    required this.onDrawVowel,
    required this.onDiscardSelected,
    required this.onGetHint,
    required this.onUndo,
    required this.onSubmitTurn,
  });

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;
    final isHighContrast = settings.isHighContrast;
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final buttonHeight = isCompact ? 48.0 : 56.0;
    final rowSpacing = isCompact ? 4.0 : 8.0;
    String hintText = isAdminMode ? "힌트 (무제한)" : "힌트 ($hintRemaining/3)";
    String discardText = isAdminMode ? "패 버리기" : "패 버리기 ($discardRemaining/2)";

    return Container(
      padding: EdgeInsets.all(isCompact ? 8 : 12),
      color: Colors.white,
      child: IconTheme(
        data: IconThemeData(size: isCompact ? 20 : 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isInteractive ? onDrawConsonant : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isHighContrast
                          ? settings.consonantBgColor
                          : Colors.blue.shade100,
                      foregroundColor: isHighContrast
                          ? settings.consonantTextColor
                          : Colors.blue.shade900,
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.grid_3x3),
                    label: const Text(
                      "자음 뽑기",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isInteractive ? onDrawVowel : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isHighContrast
                          ? settings.vowelBgColor
                          : Colors.amber.shade200,
                      foregroundColor: isHighContrast
                          ? settings.vowelTextColor
                          : Colors.brown.shade900,
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.grid_view),
                    label: const Text(
                      "모음 뽑기",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: rowSpacing),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isInteractive ? onDiscardSelected : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isHighContrast ? Colors.black : GamePalette.accent,
                      side: BorderSide(
                        color:
                            isHighContrast ? Colors.black : GamePalette.accent,
                        width: isHighContrast ? 2 : 1,
                      ),
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(
                      discardText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isInteractive ? onGetHint : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isHighContrast ? Colors.black : GamePalette.hint,
                      side: BorderSide(
                        color: isHighContrast ? Colors.black : GamePalette.hint,
                        width: isHighContrast ? 2 : 1,
                      ),
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: Text(
                      hintText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: rowSpacing),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isInteractive ? onUndo : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isHighContrast ? Colors.black : null,
                      side: isHighContrast
                          ? const BorderSide(color: Colors.black, width: 2)
                          : const BorderSide(color: GamePalette.line),
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.undo),
                    label: const Text(
                      "원복",
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: isInteractive ? onSubmitTurn : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isHighContrast ? Colors.black : GamePalette.felt,
                      foregroundColor: Colors.white,
                      minimumSize: Size(0, buttonHeight),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 4 : 6,
                        vertical: isCompact ? 4 : 8,
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text(
                      "턴 완료",
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

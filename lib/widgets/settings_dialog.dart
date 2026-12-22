import 'package:flutter/material.dart';
import '../services/settings_manager.dart';
import '../services/vibration_service.dart';
import '../theme/game_palette.dart';

class SettingsDialog extends StatefulWidget {
  final VoidCallback? onSettingsChanged;

  const SettingsDialog({
    super.key,
    this.onSettingsChanged,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  // 💡 설정 변경 시 상위 화면 업데이트 및 진동 피드백
  void _notifyChange() {
    widget.onSettingsChanged?.call();
    setState(() {});
  }

  // 💡 글자 크기 라벨 헬퍼
  String _getFontSizeLabel(double scale) {
    if (scale <= 0.88) return "작게 (85%)";
    if (scale <= 1.01) return "보통 (100%)";
    if (scale <= 1.16) return "크게 (115%)";
    return "매우 크게 (130%)";
  }

  // 💡 진동 세기 라벨 헬퍼
  String _getVibrationLevelLabel(int level) {
    switch (level) {
      case 1:
        return "약함 (1단계)";
      case 3:
        return "강함 (3단계)";
      case 2:
      default:
        return "보통 (2단계)";
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager.instance;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. 헤더 (타이틀 & ✕ 닫기 버튼)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.settings_rounded,
                      color: GamePalette.felt, size: 28),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                        "⚙️ 화면 및 접근성 설정",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                          color: GamePalette.ink,
                        ),
                      ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.grey, size: 26),
                    tooltip: "닫기",
                  ),
                ],
              ),

              const Divider(height: 16),

              // 2. 👁️ 실시간 미리보기 (Live Preview) 영역
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: settings.isHighContrast
                      ? Colors.white
                      : GamePalette.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: settings.isHighContrast
                        ? Colors.black
                        : GamePalette.line,
                    width: settings.isHighContrast ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "👁️ 실시간 미리보기",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: GamePalette.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 자음 타일 미리보기
                        _buildPreviewTile(
                          letter: "ㄱ",
                          bgColor: settings.consonantBgColor,
                          textColor: settings.consonantTextColor,
                          border: settings.getTileBorder(false),
                          scale: settings.fontSizeScale,
                        ),
                        const SizedBox(width: 10),
                        // 모음 타일 미리보기
                        _buildPreviewTile(
                          letter: "ㅏ",
                          bgColor: settings.vowelBgColor,
                          textColor: settings.vowelTextColor,
                          border: settings.getTileBorder(false),
                          scale: settings.fontSizeScale,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        "글자모아 화면 글씨 예시",
                        style: TextStyle(
                          fontSize: 14 * settings.fontSizeScale,
                          fontWeight: FontWeight.bold,
                          color: settings.isHighContrast
                              ? Colors.black
                              : GamePalette.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. 🔤 글자 크기 조절 (+, - 고정 위치 버튼)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "🔤 글자 크기",
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "화면 글씨 크기",
                        style: TextStyle(fontSize: 14, color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: settings.fontSizeScale > 0.86
                                ? () async {
                                    double newScale =
                                        (settings.fontSizeScale - 0.15);
                                if (newScale < 0.85) newScale = 0.85;
                                    await settings.setFontSizeScale(newScale);
                                    VibrationService.light();
                                    _notifyChange();
                                  }
                                : null,
                            icon: const Icon(Icons.remove_circle_outline,
                                size: 28, color: GamePalette.felt),
                          ),
                          // 💡 고정 너비 상자 적용 (버튼 위치 밀림 방지)
                          SizedBox(
                            width: 112,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color: GamePalette.playerTurn,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _getFontSizeLabel(settings.fontSizeScale),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: GamePalette.felt,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: settings.fontSizeScale < 1.29
                                ? () async {
                                    double newScale =
                                        (settings.fontSizeScale + 0.15);
                                    if (newScale > 1.3) newScale = 1.3;
                                    await settings.setFontSizeScale(newScale);
                                    VibrationService.light();
                                    _notifyChange();
                                  }
                                : null,
                            icon: const Icon(Icons.add_circle_outline,
                                size: 28, color: GamePalette.felt),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              const Divider(height: 20),

              // 4. 고대비 모드 스위치
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    "👁️ 고대비 모드 (선명한 색상)",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: const Text(
                    "타일과 글씨의 색상 대비를 높여 눈을 편안하게 합니다.",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  value: settings.isHighContrast,
                  activeThumbColor: GamePalette.felt,
                  activeTrackColor: GamePalette.playerTurn,
                  onChanged: (value) async {
                    await settings.setHighContrast(value);
                    VibrationService.light();
                    _notifyChange();
                  },
                ),
              ),

              const Divider(height: 20),

              // 5. 손맛 진동 피드백 스위치 & 진동 세기 (+, - 고정 위치 버튼)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "📳 손맛 진동 피드백",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: const Text(
                        "타일을 누르거나 단어를 제출할 때 손맛 진동을 줍니다.",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      value: settings.isVibrationEnabled,
                      activeThumbColor: GamePalette.felt,
                      activeTrackColor: GamePalette.playerTurn,
                      onChanged: (value) async {
                        await settings.setVibrationEnabled(value);
                        if (value) VibrationService.medium();
                        _notifyChange();
                      },
                    ),
                  ),
                  if (settings.isVibrationEnabled)
                    Container(
                      margin: const EdgeInsets.only(top: 4, bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "진동 세기",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.black87),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: settings.vibrationLevel > 1
                                    ? () async {
                                        int newLevel =
                                            settings.vibrationLevel - 1;
                                        await settings
                                            .setVibrationLevel(newLevel);
                                        VibrationService.light();
                                        _notifyChange();
                                      }
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 28, color: GamePalette.felt),
                              ),
                              // 💡 고정 너비 상자 적용 (버튼 위치 밀림 방지)
                              SizedBox(
                                width: 110,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: GamePalette.line),
                                  ),
                                  child: Text(
                                    _getVibrationLevelLabel(
                                        settings.vibrationLevel),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: GamePalette.felt,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: settings.vibrationLevel < 3
                                    ? () async {
                                        int newLevel =
                                            settings.vibrationLevel + 1;
                                        await settings
                                            .setVibrationLevel(newLevel);
                                        VibrationService.light();
                                        _notifyChange();
                                      }
                                    : null,
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 28, color: GamePalette.felt),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // 6. 설정 초기화 버튼
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    await settings.resetSettings();
                    VibrationService.light();
                    _notifyChange();
                  },
                  icon: const Icon(Icons.refresh_rounded,
                      size: 18, color: Colors.grey),
                  label: const Text(
                    "설정 초기화 (기본값으로)",
                    style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                        decoration: TextDecoration.underline),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // 7. 하단 확인 버튼
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: GamePalette.felt,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: const Text(
                  "확인",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 💡 미리보기용 타일 위젯
  Widget _buildPreviewTile({
    required String letter,
    required Color bgColor,
    required Color textColor,
    required Border border,
    required double scale,
  }) {
    return Container(
      width: 44 * scale,
      height: 50 * scale,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: border,
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(1, 1))
        ],
      ),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 22 * scale,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

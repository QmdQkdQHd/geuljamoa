import 'package:flutter/services.dart';
import 'settings_manager.dart';

class VibrationService {
  /// 💡 일반 터치/버튼 클릭 진동 (설정된 세기 반영)
  static void light() {
    if (!SettingsManager.instance.isVibrationEnabled) return;

    int level = SettingsManager.instance.vibrationLevel;
    if (level == 1) {
      HapticFeedback.selectionClick(); // 약함
    } else if (level == 2) {
      HapticFeedback.lightImpact();   // 보통
    } else {
      HapticFeedback.mediumImpact();  // 강함
    }
  }

  /// 💡 제출/성공 손맛 진동 (설정 세기보다 한 단계 묵직하게)
  static void medium() {
    _strongerFeedback();
  }

  /// 설정한 세기보다 한 단계 강한 햅틱을 재생합니다.
  static void _strongerFeedback() {
    if (!SettingsManager.instance.isVibrationEnabled) return;

    int level = SettingsManager.instance.vibrationLevel;
    if (level == 1) {
      HapticFeedback.lightImpact();
    } else if (level == 2) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  /// 💡 경고/승리 진동
  static void warning() => _strongerFeedback();

  static void heavy() => _strongerFeedback();
}
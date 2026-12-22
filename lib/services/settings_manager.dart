import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/game_palette.dart';

class SettingsManager extends ChangeNotifier {
  static final SettingsManager instance = SettingsManager._internal();
  factory SettingsManager() => instance;
  SettingsManager._internal();

  static const String _keyFontSize = "setting_font_size_scale";
  static const String _keyHighContrast = "setting_high_contrast";
  static const String _keyVibration = "setting_vibration";
  static const String _keyVibrationLevel = "setting_vibration_level";

  double _fontSizeScale = 1.0;
  bool _isHighContrast = false;
  bool _isVibrationEnabled = true;
  int _vibrationLevel = 2; // 💡 진동 세기 (1: 약함, 2: 보통, 3: 강함)

  double get fontSizeScale => _fontSizeScale;
  bool get isHighContrast => _isHighContrast;
  bool get isVibrationEnabled => _isVibrationEnabled;
  int get vibrationLevel => _vibrationLevel; // 💡 세기 읽기

  /// 💡 저장된 설정 불러오기
  static Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    instance._fontSizeScale = prefs.getDouble(_keyFontSize) ?? 1.0;
    instance._isHighContrast = prefs.getBool(_keyHighContrast) ?? false;
    instance._isVibrationEnabled = prefs.getBool(_keyVibration) ?? true;
    instance._vibrationLevel = prefs.getInt(_keyVibrationLevel) ?? 2;
    instance.notifyListeners();
  }

  /// 💡 글자 크기 변경
  Future<void> setFontSizeScale(double scale) async {
    _fontSizeScale = scale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyFontSize, scale);
    notifyListeners();
  }

  /// 💡 고대비 모드 변경
  Future<void> setHighContrast(bool value) async {
    _isHighContrast = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHighContrast, value);
    notifyListeners();
  }

  /// 💡 진동 ON/OFF 변경
  Future<void> setVibrationEnabled(bool value) async {
    _isVibrationEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyVibration, value);
    notifyListeners();
  }

  /// 💡 진동 세기 변경 (1~3단계)
  Future<void> setVibrationLevel(int level) async {
    if (level < 1 || level > 3) return;
    _vibrationLevel = level;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyVibrationLevel, level);
    notifyListeners();
  }

  /// 💡 설정 초기화
  Future<void> resetSettings() async {
    _fontSizeScale = 1.0;
    _isHighContrast = false;
    _isVibrationEnabled = true;
    _vibrationLevel = 2;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyFontSize, 1.0);
    await prefs.setBool(_keyHighContrast, false);
    await prefs.setBool(_keyVibration, true);
    await prefs.setInt(_keyVibrationLevel, 2);
    notifyListeners();
  }

  // 🎨 [자음 타일] 색상
  Color get consonantBgColor =>
      _isHighContrast ? const Color(0xFF001D4A) : GamePalette.consonantTile;

  Color get consonantTextColor =>
      _isHighContrast ? Colors.white : GamePalette.consonantInk;

  // 🎨 [모음 타일] 색상
  Color get vowelBgColor =>
      _isHighContrast ? const Color(0xFFFF8C00) : GamePalette.vowelTile;

  Color get vowelTextColor =>
      _isHighContrast ? Colors.black : GamePalette.vowelInk;

  // 🎨 [타일 테두리]
  Border getTileBorder(bool isSelected) {
    if (_isHighContrast) {
      return isSelected
          ? Border.all(color: const Color(0xFFFF0055), width: 3.5)
          : Border.all(color: Colors.black, width: 3.0);
    }
    return isSelected
        ? Border.all(color: GamePalette.accent, width: 3)
        : Border.all(color: GamePalette.tileBorder, width: 1.5);
  }
}

import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_difficulty.dart';

class ScoreManager {
  static const String _prefix = "high_score_";

  /// 💡 난이도별 최고 점수 가져오기
  static Future<int> getHighScore(AiDifficulty difficulty) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_prefix${difficulty.name}') ?? 0;
  }

  /// 💡 난이도별 최고 점수 및 신기록 여부 저장
  static Future<bool> saveScore(AiDifficulty difficulty, int score) async {
    final prefs = await SharedPreferences.getInstance();
    int currentHigh = await getHighScore(difficulty);
    if (score > currentHigh) {
      await prefs.setInt('$_prefix${difficulty.name}', score);
      return true; // 신기록 달성
    }
    return false;
  }

  /// 💡 점수 기준 별 텍스트 반환 (50점: ⭐, 100점: ⭐⭐, 200점: ⭐⭐⭐)
  static String getStarsDisplay(int score) {
    if (score >= 200) return "⭐⭐⭐";
    if (score >= 100) return "⭐⭐";
    if (score >= 50) return "⭐";
    return "☆☆☆";
  }

  /// 💡 달성한 별 개수 정수 반환 (0~3)
  static int getStarCount(int score) {
    if (score >= 200) return 3;
    if (score >= 100) return 2;
    if (score >= 50) return 1;
    return 0;
  }
}
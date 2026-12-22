enum AiDifficulty {
  easy,
  medium,
  hard,
  veryHard,
}

extension AiDifficultyExtension on AiDifficulty {
  /// 낼 단어가 있어도 타일만 뽑고 넘어갈 확률
  double get passChance {
    switch (this) {
      case AiDifficulty.easy:
        return 0.7;
      case AiDifficulty.medium:
        return 0.5;
      case AiDifficulty.hard:
      case AiDifficulty.veryHard:
        return 0;
    }
  }

  String get label {
    switch (this) {
      case AiDifficulty.easy:
        return "🌱 쉬움";
      case AiDifficulty.medium:
        return "🌿 보통";
      case AiDifficulty.hard:
        return "🔥 어려움";
      case AiDifficulty.veryHard:
        return "👑 매우 어려움";
    }
  }

  String get description {
    switch (this) {
      case AiDifficulty.easy:
        return "쪼개기를 쓰지 않고, 짧은 단어 위주로 천천히 플레이합니다.";
      case AiDifficulty.medium:
        return "기본 단어를 탐색하며 간혹 1단계 쪼개기를 사용합니다.";
      case AiDifficulty.hard:
        return "바닥을 활발히 쪼개며 연쇄 조합을 적극 활용합니다.";
      case AiDifficulty.veryHard:
        return "모든 경우의 수를 계산하여 가장 점수가 높은 단어를 만들어냅니다.";
    }
  }
}

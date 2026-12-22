class ScoreCalculator {
  /// 단어 글자 수에 따른 가산점
  static int calculateWordScore(String word) {
    int length = word.length;
    if (length < 2) return 0;

    switch (length) {
      case 2:
        return 20;
      case 3:
        return 40;
      case 4:
        return 70;
      default:
        return 70 + (length - 4) * 40;
    }
  }

  /// 작혼식 최종 PT 환산 연산
  static int calculateFinalPT({required int myScore, required int rank}) {
    int uma = 0;
    if (rank == 1) {
      uma = 30;
    } else if (rank == 2) uma = 10;
    else if (rank == 4) uma = -10;

    double basePt = (myScore - 100) / 10.0;
    return (basePt + uma).round();
  }
}
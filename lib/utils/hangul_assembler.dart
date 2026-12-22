class HangulAssembler {
  static const List<String> initials = [
    'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'
  ];
  static const List<String> medials = [
    'ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', 'ㅙ', 'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ'
  ];
  static const List<String> finals = [
    '', 'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ', 'ㄼ', 'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ'
  ];

  /// 게임 타일(기본 자모)만으로 나눈 모양
  static const Map<String, String> _basicTiles = {
    'ㄲ': 'ㄱㄱ', 'ㄸ': 'ㄷㄷ', 'ㅃ': 'ㅂㅂ', 'ㅆ': 'ㅅㅅ', 'ㅉ': 'ㅈㅈ',
    'ㄳ': 'ㄱㅅ', 'ㄵ': 'ㄴㅈ', 'ㄶ': 'ㄴㅎ', 'ㄺ': 'ㄹㄱ', 'ㄻ': 'ㄹㅁ', 'ㄼ': 'ㄹㅂ',
    'ㄽ': 'ㄹㅅ', 'ㄾ': 'ㄹㅌ', 'ㄿ': 'ㄹㅍ', 'ㅀ': 'ㄹㅎ', 'ㅄ': 'ㅂㅅ',
    'ㅐ': 'ㅏㅣ', 'ㅒ': 'ㅑㅣ', 'ㅔ': 'ㅓㅣ', 'ㅖ': 'ㅕㅣ', 'ㅘ': 'ㅗㅏ', 'ㅙ': 'ㅗㅏㅣ',
    'ㅚ': 'ㅗㅣ', 'ㅝ': 'ㅜㅓ', 'ㅞ': 'ㅜㅓㅣ', 'ㅟ': 'ㅜㅣ', 'ㅢ': 'ㅡㅣ',
  };

  /// 단어를 타일 순서로 나눕니다. ("학교" -> "ㅎㅏㄱㄱㅛ")
  static String toTiles(String word) {
    final result = StringBuffer();
    for (final code in word.codeUnits) {
      final syllable = code - 0xAC00;
      if (syllable < 0 || syllable > 11171) {
        result.writeCharCode(code);
        continue;
      }
      for (final jamo in [
        initials[syllable ~/ 588],
        medials[syllable % 588 ~/ 28],
        finals[syllable % 28],
      ]) {
        result.write(_basicTiles[jamo] ?? jamo);
      }
    }
    return result.toString();
  }

  /// 💡 이중 자음/모음 자동 조합 ('ㄱ'+'ㄱ'->'ㄲ', 'ㅏ'+'ㅣ'->'ㅐ', 'ㅗ'+'ㅏ'->'ㅘ' 등)
  static List<String> combineJamos(List<String> jamos) {
    List<String> res = [];
    int i = 0;
    int n = jamos.length;

    while (i < n) {
      if (i + 1 < n) {
        String pair = jamos[i] + jamos[i + 1];
        // 쌍자음
        if (pair == 'ㄱㄱ') { res.add('ㄲ'); i += 2; continue; }
        if (pair == 'ㄷㄷ') { res.add('ㄸ'); i += 2; continue; }
        if (pair == 'ㅂㅂ') { res.add('ㅃ'); i += 2; continue; }
        if (pair == 'ㅅㅅ') { res.add('ㅆ'); i += 2; continue; }
        if (pair == 'ㅈㅈ') { res.add('ㅉ'); i += 2; continue; }

        // 이중모음
        if (pair == 'ㅏㅣ') { res.add('ㅐ'); i += 2; continue; }
        if (pair == 'ㅑㅣ') { res.add('ㅒ'); i += 2; continue; }
        if (pair == 'ㅓㅣ') { res.add('ㅔ'); i += 2; continue; }
        if (pair == 'ㅕㅣ') { res.add('ㅖ'); i += 2; continue; }

        if (pair == 'ㅗㅏ') {
          if (i + 2 < n && jamos[i + 2] == 'ㅣ') {
            res.add('ㅙ'); i += 3; continue;
          }
          res.add('ㅘ'); i += 2; continue;
        }
        if (pair == 'ㅗㅐ') { res.add('ㅙ'); i += 2; continue; }
        if (pair == 'ㅗㅣ') { res.add('ㅚ'); i += 2; continue; }

        if (pair == 'ㅜㅓ') {
          if (i + 2 < n && jamos[i + 2] == 'ㅣ') {
            res.add('ㅞ'); i += 3; continue;
          }
          res.add('ㅝ'); i += 2; continue;
        }
        if (pair == 'ㅜㅔ') { res.add('ㅞ'); i += 2; continue; }
        if (pair == 'ㅜㅣ') { res.add('ㅟ'); i += 2; continue; }

        if (pair == 'ㅡㅣ') { res.add('ㅢ'); i += 2; continue; }
      }
      res.add(jamos[i]);
      i++;
    }
    return res;
  }

  /// 💡 자음/모음 타일 배열을 완성형 한글 단어로 조합 ('ㄷ','ㅗ','ㅍ','ㅗ' -> "도포")
  static String assemble(List<String> rawJamos) {
    List<String> jamos = combineJamos(rawJamos);
    StringBuffer result = StringBuffer();
    int i = 0;
    int n = jamos.length;

    while (i < n) {
      if (initials.contains(jamos[i]) && i + 1 < n && medials.contains(jamos[i + 1])) {
        int initIdx = initials.indexOf(jamos[i]);
        int medIdx = medials.indexOf(jamos[i + 1]);
        int finalIdx = 0;

        i += 2;

        if (i < n && finals.contains(jamos[i])) {
          // 다음 글자의 초성인 경우 종성으로 가져가지 않음
          if (i + 1 < n && medials.contains(jamos[i + 1])) {
            // 종성 없음
          } else {
            if (i + 1 < n && finals.contains(jamos[i] + jamos[i + 1])) {
              if (i + 2 < n && medials.contains(jamos[i + 2])) {
                finalIdx = finals.indexOf(jamos[i]);
                i += 1;
              } else {
                finalIdx = finals.indexOf(jamos[i] + jamos[i + 1]);
                i += 2;
              }
            } else {
              finalIdx = finals.indexOf(jamos[i]);
              i += 1;
            }
          }
        }

        int code = 0xAC00 + (initIdx * 21 + medIdx) * 28 + finalIdx;
        result.writeCharCode(code);
      } else {
        result.write(jamos[i]);
        i++;
      }
    }

    return result.toString();
  }
}

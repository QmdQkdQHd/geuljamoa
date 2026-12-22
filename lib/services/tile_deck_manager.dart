import 'dart:math';
import '../models/tile.dart';

class TileDeckManager {
  List<Tile> _consonantDeck = [];
  List<Tile> _vowelDeck = [];

  final Random _random = Random();

  // 1. 순수 기초 자음 14개만 포함
  static const Map<String, int> consonantFrequencies = {
    'ㄱ': 9, 'ㅇ': 10, 'ㄴ': 8, 'ㄹ': 8, 'ㅅ': 8,
    'ㄷ': 8, 'ㅁ': 7, 'ㅂ': 8, 'ㅈ': 8, 'ㅎ': 6,
    'ㅊ': 5, 'ㅋ': 5, 'ㅌ': 5, 'ㅍ': 5,
  };

  // 2. 순수 기초 모음 10개만 포함 (ㅐ, ㅔ 포함 복합 모음 완전 제거)
  // 조합의 핵심인 'ㅣ', 'ㅏ', 'ㅓ', 'ㅗ', 'ㅜ', 'ㅡ' 비중 보충
  static const Map<String, int> vowelFrequencies = {
    'ㅣ': 16, 'ㅏ': 12, 'ㅓ': 10, 'ㅗ': 10, 'ㅜ': 9, 'ㅡ': 8,
    'ㅑ': 4, 'ㅕ': 4, 'ㅛ': 3, 'ㅠ': 4,
  };

  TileDeckManager() {
    resetAndShuffle();
  }

  void resetAndShuffle() {
    _consonantDeck.clear();
    _vowelDeck.clear();

    int tileId = 1;

    consonantFrequencies.forEach((letter, count) {
      for (int i = 0; i < count; i++) {
        _consonantDeck.add(Tile(
          id: 'c_${tileId++}',
          letter: letter,
          type: TileType.consonant,
        ));
      }
    });

    vowelFrequencies.forEach((letter, count) {
      for (int i = 0; i < count; i++) {
        _vowelDeck.add(Tile(
          id: 'v_${tileId++}',
          letter: letter,
          type: TileType.vowel,
        ));
      }
    });

    _consonantDeck.shuffle(_random);
    _vowelDeck.shuffle(_random);
  }

  List<Tile> drawInitialHand() {
    List<Tile> hand = [];
    for (int i = 0; i < 3; i++) {
      Tile? c = drawConsonant();
      if (c != null) hand.add(c);
    }
    for (int i = 0; i < 3; i++) {
      Tile? v = drawVowel();
      if (v != null) hand.add(v);
    }
    return hand;
  }

  Tile? drawConsonant() {
    if (_consonantDeck.isEmpty) return null;
    return _consonantDeck.removeLast();
  }

  Tile? drawVowel() {
    if (_vowelDeck.isEmpty) return null;
    return _vowelDeck.removeLast();
  }

  int get remainingConsonants => _consonantDeck.length;
  int get remainingVowels => _vowelDeck.length;

  int get remainingTilesCount => _consonantDeck.length + _vowelDeck.length;
  bool get hasTilesLeft => remainingTilesCount > 0;
}
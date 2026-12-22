import 'package:flutter_test/flutter_test.dart';
import 'package:application/models/ai_difficulty.dart';
import 'package:application/models/tile.dart';
import 'package:application/services/ai_opponent_service.dart';
import 'package:application/services/board_engine.dart';
import 'package:application/services/hint_service.dart';
import 'package:application/services/tile_deck_manager.dart';
import 'package:application/services/word_index.dart';
import 'package:application/utils/hangul_assembler.dart';

int _nextId = 0;

List<Tile> tiles(String letters) => letters
    .split('')
    .map((letter) => Tile(
          id: '${_nextId++}',
          letter: letter,
          type: HangulAssembler.medials.contains(letter)
              ? TileType.vowel
              : TileType.consonant,
        ))
    .toList();

String wordOf(String letters) => BoardEngine.assembleWord(tiles(letters));

void main() {
  test('받침과 다음 글자의 첫소리가 이어지는 단어도 사전대로 읽는다', () {
    WordIndex.load(['학교', '국가', '닭장', '읽다', '까치', '왜가리']);
    expect(wordOf('ㅎㅏㄱㄱㅛ'), '학교');
    expect(wordOf('ㄱㅜㄱㄱㅏ'), '국가');
    expect(wordOf('ㄷㅏㄹㄱㅈㅏㅇ'), '닭장');
    expect(wordOf('ㅇㅣㄹㄱㄷㅏ'), '읽다');
    expect(wordOf('ㄱㄱㅏㅊㅣ'), '까치');
    expect(wordOf('ㅇㅗㅏㅣㄱㅏㄹㅣ'), '왜가리');
  });

  test('사전에 없는 단어만 잘못된 단어로 알려준다', () {
    WordIndex.load(['학교']);
    final board = BoardEngine()..setBoardGroups([tiles('ㅎㅏㄱㄱㅛ')]);
    expect(board.findInvalidWord(), isNull);
    board.setBoardGroups([tiles('ㅎㅏㄱㄱㅛ'), tiles('ㄴㅏㅂㅣ')]);
    expect(board.findInvalidWord(), '나비');
  });

  group('AI', () {
    test('쉬울수록 낼 단어가 있어도 자주 넘어간다', () async {
      WordIndex.load(['나비']);
      const expected = {
        AiDifficulty.easy: 0.3,
        AiDifficulty.medium: 0.5,
        AiDifficulty.hard: 1.0,
        AiDifficulty.veryHard: 1.0,
      };
      for (final MapEntry(key: difficulty, value: rate) in expected.entries) {
        int played = 0;
        for (int i = 0; i < 2000; i++) {
          final ai = AiOpponentService(difficulty: difficulty)
            ..aiHand = tiles('ㄴㅏㅂㅣㅋ');
          final result = await ai.playTurn(
              deckManager: TileDeckManager(), boardEngine: BoardEngine());
          if (result.scoreGained == 20 && ai.aiHand.length == 1) played++;
        }
        expect(played / 2000, closeTo(rate, 0.06), reason: difficulty.label);
      }
    });

    test('바닥 단어 앞에 손패를 붙여 새 단어를 만든다', () async {
      WordIndex.load(['가방', '책가방']);
      final board = BoardEngine()..setBoardGroups([tiles('ㄱㅏㅂㅏㅇ')]);
      final ai = AiOpponentService(difficulty: AiDifficulty.hard)
        ..aiHand = tiles('ㄱㅊㅣㅏ');
      final result =
          await ai.playTurn(deckManager: TileDeckManager(), boardEngine: board);
      expect(result.scoreGained, 45);
      expect(ai.aiHand, isEmpty);
      expect(board.boardGroups.map(BoardEngine.assembleWord), ['책가방']);
    });

    test('자음과 모음 중 모자란 쪽을 뽑는다', () async {
      WordIndex.load(['나비']);
      final ai = AiOpponentService()..aiHand = tiles('ㅋㅌㅍㅏ');
      await ai.playTurn(
          deckManager: TileDeckManager(), boardEngine: BoardEngine());
      expect(ai.aiHand.last.type, TileType.vowel);
    });
  });

  group('힌트', () {
    Future<HintResult?> hint(String hand, List<String> board) =>
        HintService.findComprehensiveHint(
          myHand: tiles(hand),
          workingPool: [],
          boardGroups: board.map(tiles).toList(),
        );

    test('손패만으로 만드는 단어를 먼저 알려준다', () async {
      WordIndex.load(['나비', '가방', '책가방']);
      final result = await hint('ㅂㅣㄴㅏㅋ', ['ㄱㅏㅂㅏㅇ']);
      expect(result!.word, '나비');
      expect(result.matchedTiles.map((t) => t.letter).join(), 'ㄴㅏㅂㅣ');
      expect(result.unpackGroupIndex, isNull);
    });

    test('바닥 단어를 풀어 남는 타일 없이 두 단어로 나눈다', () async {
      WordIndex.load(['가방', '바다', '강가']);
      final result = await hint('ㄷㅏㄱㅏ', ['ㄱㅏㅂㅏㅇ']);
      expect({result!.word, ...result.additionalWords!}, {'바다', '강가'});
      expect(result.unpackedWord, '가방');
    });

    test('바닥 타일이 남거나 손패를 쓰지 않는 답은 알려주지 않는다', () async {
      WordIndex.load(['가방', '바다']);
      expect(await hint('ㄷㅏ', ['ㄱㅏㅂㅏㅇ']), isNull);
    });
  });
}

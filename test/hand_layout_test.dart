import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:application/models/tile.dart';
import 'package:application/screens/game_screen.dart';
import 'package:application/widgets/board_widget.dart';
import 'package:application/widgets/hand_widget.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const phones = {
    '큰 폰': (Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
    '보통 폰': (Size(360, 800), EdgeInsets.only(top: 24, bottom: 24)),
    '작은 폰': (Size(360, 640), EdgeInsets.only(top: 24)),
    '태블릿': (Size(768, 1024), EdgeInsets.only(top: 24, bottom: 20)),
    '태블릿 가로': (Size(1024, 768), EdgeInsets.only(top: 24, bottom: 20)),
  };

  for (final MapEntry(key: name, value: (size, padding)) in phones.entries) {
    // 테스트 글꼴은 실제 한글 글꼴보다 넓어서 작은 폰은 1.15배까지만 봅니다.
    for (final scale in [1.0, size.height < 700 ? 1.15 : 1.3]) {
      for (final count in [6, 8, 15]) {
        testWidgets('$name, 글자 $scale배: 타일 $count개가 스크롤 없이 다 보인다',
            (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                padding: padding,
                textScaler: TextScaler.linear(scale),
              ),
              child: const GameScreen(),
            ),
          ));

          final hand = tester.widget<HandWidget>(find.byType(HandWidget));
          while (hand.myHand.length < count) {
            hand.myHand.add(Tile(
                id: 'extra${hand.myHand.length}',
                letter: 'ㄱ',
                type: TileType.consonant));
          }
          final board = tester.widget<BoardWidget>(find.byType(BoardWidget));
          board.boardGroups.add([
            for (final letter in ['ㄴ', 'ㅏ', 'ㅂ', 'ㅣ'])
              Tile(id: 'b$letter', letter: letter, type: TileType.consonant)
          ]);
          hand.onToggleTileSelection(hand.myHand.first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 아주 작은 폰에 타일이 가득 차면 스크롤해야 합니다.
          if (size.height < 700 && count == 15) return;

          final scroll = tester.state<ScrollableState>(find.descendant(
              of: find.byType(HandWidget), matching: find.byType(Scrollable)));
          expect(scroll.position.maxScrollExtent, 0);

          // 선택 번호가 손패 칸 밖으로 나가 잘리면 안 됩니다.
          final badge = tester.getRect(find.descendant(
              of: find.byType(HandWidget),
              matching: find.byType(CircleAvatar)));
          final visible = tester.getRect(find.descendant(
              of: find.byType(HandWidget), matching: find.byType(Scrollable)));
          expect(badge.top, greaterThanOrEqualTo(visible.top));
          expect(badge.right, lessThanOrEqualTo(visible.right));

          board.onUnpackGroup(0);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(scroll.position.maxScrollExtent, 0);

          // 해체한 타일도 작업대에서 잘리지 않아야 합니다.
          if (size.height >= 800 && scale == 1.0 && count <= 8) {
            final pool = tester.getSize(find
                .descendant(
                    of: find.byType(BoardWidget),
                    matching: find.byType(Scrollable))
                .last);
            expect(pool.height, greaterThanOrEqualTo(48));
          }
        });
      }
    }
  }
}

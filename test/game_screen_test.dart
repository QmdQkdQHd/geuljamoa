import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:application/screens/game_screen.dart';
import 'package:application/widgets/hand_widget.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openGame(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GameScreen())),
          child: const Text('열기'),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  HandWidget hand(WidgetTester tester) =>
      tester.widget<HandWidget>(find.byType(HandWidget));

  testWidgets('바닥에 놓은 채로 패를 버려 단어 검사를 건너뛸 수 없다', (tester) async {
    await openGame(tester);
    hand(tester).onToggleTileSelection(hand(tester).myHand.first);
    await tester.pump();
    await tester.tap(find.text('바닥에 놓기'));
    await tester.pump();
    expect(hand(tester).myHand, hasLength(5));

    hand(tester).onToggleTileSelection(hand(tester).myHand.first);
    await tester.pump();
    await tester.tap(find.textContaining('버리기'));
    await tester.pump();

    expect(hand(tester).isInteractive, isTrue, reason: '턴이 넘어가면 안 된다');
    expect(find.textContaining('[원복]'), findsWidgets);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('AI 차례에 게임을 나가도 오류가 없다', (tester) async {
    await openGame(tester);
    await tester.tap(find.text('자음 뽑기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI 차례에 새 게임을 시작하면 이전 차례가 이어지지 않는다', (tester) async {
    await openGame(tester);
    await tester.tap(find.text('자음 뽑기'));
    await tester.pump();
    await tester.tap(find.byTooltip('현재 게임을 끝내고 새 게임 시작'));
    await tester.pump(const Duration(milliseconds: 20));
    tester
        .widget<ElevatedButton>(find.ancestor(
            of: find.text('새 게임 시작'), matching: find.byType(ElevatedButton)))
        .onPressed!();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('게임 시작!'), findsOneWidget);
    expect(find.textContaining('AI가'), findsNothing);
  });

}

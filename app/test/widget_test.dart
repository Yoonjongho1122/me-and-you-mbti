import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/main.dart';
import 'package:me_and_you_mbti/state/app_state.dart';

void main() {
  late AppState state;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    state = AppState.withSamples(clock: () => DateTime(2026, 12, 21, 10));
    await tester.pumpWidget(MeAndYouApp(state: state));
  }

  testWidgets('홈에 내 MBTI, 남은 궁합, 관계 3개가 보인다', (tester) async {
    await pumpApp(tester);
    expect(find.text('ENFP'), findsOneWidget);
    expect(find.text('1개 남음'), findsOneWidget);
    expect(find.text('썸남'), findsOneWidget);
    expect(find.text('베프'), findsOneWidget);
    expect(find.text('팀장님'), findsOneWidget);
    // 아직 안 본 궁합은 등급을 숨긴다.
    expect(find.text('골드'), findsNothing);
  });

  testWidgets('궁합을 열면 점수가 보이고, 무료는 두 번째 관계를 못 연다', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('썸남'));
    await tester.pumpAndSettle();
    expect(find.text('궁합 결과'), findsOneWidget);
    expect(find.text('골드'), findsOneWidget);
    expect(find.text('60 / 100점', findRichText: true), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('0개 남음'), findsOneWidget);

    await tester.tap(find.text('베프'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 궁합을 다 봤어요'), findsOneWidget);
  });

  testWidgets('관계를 추가하면 궁합 화면으로 간다', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('관계 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '동기');
    await tester.tap(find.text('직장'));
    await tester.tap(find.text('N'));
    await tester.pump();
    await tester.tap(find.text('T'));
    await tester.pump();
    expect(find.text('INTJ'), findsOneWidget);

    await tester.tap(find.text('저장하고 궁합 보기'));
    await tester.pumpAndSettle();
    expect(find.text('궁합 결과'), findsOneWidget);
    expect(find.text('챌린저'), findsOneWidget);
    expect(state.relations, hasLength(4));
  });

  testWidgets('무료는 AI 상담이 잠겨 있고, 프리미엄은 상담할 수 있다', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('상담'));
    await tester.pumpAndSettle();
    expect(find.text('AI 상담은 프리미엄 전용이에요'), findsOneWidget);

    state.setPremium(true);
    await tester.pumpAndSettle();
    expect(find.text('이번 달 100회 남음'), findsOneWidget);

    await tester.tap(find.text('썸남 · ISFJ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '답장이 하루 넘게 없어요');
    await tester.tap(find.byTooltip('보내기'));
    await tester.pumpAndSettle();
    expect(find.text('답장 추천'), findsOneWidget);
    expect(find.text('이번 달 99회 남음'), findsOneWidget);
  });
}

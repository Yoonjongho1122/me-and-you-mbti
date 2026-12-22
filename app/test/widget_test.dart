import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/billing/billing.dart';
import 'package:me_and_you_mbti/main.dart';

import 'fake_server.dart';

void main() {
  late FakeServer server;

  setUp(() => server = FakeServer());

  Future<void> pumpApp(WidgetTester tester, {bool signedIn = true}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (signedIn) server.signIn();
    await tester.pumpWidget(MeAndYouApp(state: server.state));
    server.state.start();
    await tester.pumpAndSettle();
  }

  testWidgets('비밀번호가 틀리면 이유를 보여주고, 맞으면 홈으로 간다', (tester) async {
    await pumpApp(tester, signedIn: false);
    await tester.enterText(find.byKey(const Key('email')), FakeServer.email);
    await tester.enterText(find.byKey(const Key('password')), 'wrong');
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    expect(find.text('이메일 또는 비밀번호가 맞지 않아요'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('password')), FakeServer.password);
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    expect(find.text('종호님, 안녕하세요'), findsOneWidget);
  });

  testWidgets('가입하면 고른 MBTI로 시작한다', (tester) async {
    await pumpApp(tester, signedIn: false);
    await tester.tap(find.text('처음이에요. 회원가입'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'new@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'password1');
    await tester.enterText(find.byKey(const Key('nickname')), '종호');
    await tester.tap(find.text('I'));
    await tester.pump();
    await tester.tap(find.text('가입하고 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('INFP'), findsOneWidget);
    expect(find.textContaining('아직 등록한 관계가 없어요'), findsOneWidget);
  });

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

    await tester.tap(find.widgetWithText(FilledButton, '프리미엄 보기'));
    await tester.pumpAndSettle();
    expect(find.text('월 ₩1,900에 시작하기'), findsOneWidget);
  });

  Future<void> openPremiumTab(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('프리미엄'));
    await tester.pumpAndSettle();
  }

  testWidgets('결제하면 바로 프리미엄이 켜지고 내 ID로 산다', (tester) async {
    await openPremiumTab(tester);
    await tester.tap(find.text('월 ₩1,900에 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('프리미엄이 켜졌어요'), findsOneWidget);
    expect(find.text('프리미엄 이용 중이에요'), findsOneWidget);
    expect(server.billing.buyers, ['user-1']);

    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    expect(find.text('20개 남음'), findsOneWidget);
  });

  testWidgets('결제창을 닫으면 아무 일도 없고, 실패하면 이유를 보여준다', (tester) async {
    server.billing.cancel = true;
    await openPremiumTab(tester);
    await tester.tap(find.text('월 ₩1,900에 시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(server.requests, isNot(contains('POST /subscription/sync')));

    server.billing.error = const BillingException('결제하지 못했어요');
    await tester.tap(find.text('월 ₩1,900에 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('결제하지 못했어요'), findsOneWidget);
    expect(find.text('프리미엄 이용 중이에요'), findsNothing);
  });

  testWidgets('결제 뒤 서버 확인이 실패하면 안내하고, 구매 복원으로 켤 수 있다', (tester) async {
    server.syncDown = true;
    await openPremiumTab(tester);
    await tester.tap(find.text('월 ₩1,900에 시작하기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('결제는 끝났는데'), findsOneWidget);

    server.syncDown = false;
    await tester.tap(find.text('구매 복원'));
    await tester.pumpAndSettle();
    expect(find.text('프리미엄 이용 중이에요'), findsOneWidget);
  });

  testWidgets('산 적이 없으면 복원할 구독이 없다고 알려준다', (tester) async {
    await openPremiumTab(tester);
    await tester.tap(find.text('구매 복원'));
    await tester.pumpAndSettle();
    expect(find.text('복원할 구독이 없어요'), findsOneWidget);
  });

  testWidgets('결제 키가 없는 빌드는 준비 중이라고 알려준다', (tester) async {
    server.noBilling = true;
    await openPremiumTab(tester);
    await tester.tap(find.text('월 1,900원에 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('결제는 아직 준비 중이에요'), findsOneWidget);
  });

  testWidgets('카드를 빠르게 두 번 눌러도 궁합 화면은 하나만 열린다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('썸남'));
    await tester.tap(find.text('썸남'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('궁합 결과'), findsNothing);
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
    expect(server.relations.last, containsPair('nickname', '동기'));
    expect(server.relations.last, containsPair('type', 'WORK'));
    expect(server.relations.last, containsPair('mbti', 'INTJ'));
  });

  Future<void> openMenu(WidgetTester tester, String nickname, String action) async {
    await tester.tap(find.byTooltip('$nickname 메뉴'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('관계를 수정하면 홈에 바로 보이고, 궁합 횟수는 쓰지 않는다', (tester) async {
    await pumpApp(tester);
    await openMenu(tester, '썸남', '수정');
    expect(find.text('관계 수정'), findsOneWidget);
    expect(find.widgetWithText(TextField, '썸남'), findsOneWidget);
    expect(find.textContaining('MBTI를 바꾸면'), findsNothing);

    await tester.enterText(find.byType(TextField), '남친');
    await tester.tap(find.text('E'));
    await tester.pump();
    expect(find.textContaining('MBTI를 바꾸면'), findsOneWidget);
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(find.text('남친'), findsOneWidget);
    expect(find.text('연애 · ESFJ'), findsOneWidget);
    expect(find.text('1개 남음'), findsOneWidget);
  });

  testWidgets('삭제는 한 번 더 묻고, 취소하면 그대로 둔다', (tester) async {
    await pumpApp(tester);
    await openMenu(tester, '썸남', '삭제');
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.text('썸남'), findsOneWidget);

    await openMenu(tester, '썸남', '삭제');
    await tester.tap(find.widgetWithText(TextButton, '삭제'));
    await tester.pumpAndSettle();
    expect(find.text('썸남'), findsNothing);
    expect(find.text('등록한 관계 2개'), findsOneWidget);
    expect(find.text('삭제했어요'), findsOneWidget);
  });

  testWidgets('상담하던 관계를 지우면 상담 탭이 비고 다시 고르게 한다', (tester) async {
    server.premium = true;
    await pumpApp(tester);
    await tester.tap(find.text('상담'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('썸남 · ISFJ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '답장이 없어요');
    await tester.tap(find.byTooltip('보내기'));
    await tester.pumpAndSettle();
    expect(find.text('셋'), findsOneWidget);

    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    await openMenu(tester, '썸남', '삭제');
    await tester.tap(find.widgetWithText(TextButton, '삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('상담'));
    await tester.pumpAndSettle();
    expect(find.text('셋'), findsNothing);
    expect(find.text('누구와의 고민인가요?'), findsOneWidget);
    expect(find.text('썸남 · ISFJ'), findsNothing);
  });

  testWidgets('무료는 AI 상담이 잠겨 있다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('상담'));
    await tester.pumpAndSettle();
    expect(find.text('AI 상담은 프리미엄 전용이에요'), findsOneWidget);
  });

  testWidgets('AI가 실패하면 적은 내용이 남아 있고, 다시 보내면 답을 받는다', (tester) async {
    server
      ..premium = true
      ..aiDown = true;
    await pumpApp(tester);
    await tester.tap(find.text('상담'));
    await tester.pumpAndSettle();
    expect(find.text('무제한'), findsWidgets);

    await tester.tap(find.text('썸남 · ISFJ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '답장이 하루 넘게 없어요');
    await tester.tap(find.byTooltip('보내기'));
    await tester.pumpAndSettle();
    expect(find.text('지금은 답변을 만들지 못했어요'), findsOneWidget);
    expect(find.text('답장이 하루 넘게 없어요'), findsOneWidget);

    server.aiDown = false;
    await tester.tap(find.byTooltip('보내기'));
    await tester.pumpAndSettle();
    expect(find.text('받은 상황: 답장이 하루 넘게 없어요'), findsOneWidget);
    expect(find.text('셋'), findsOneWidget);
  });

  testWidgets('궁합 화면을 보다가 로그인이 만료되면 로그인 화면이 보인다', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('썸남'));
    await tester.pumpAndSettle();
    server
      ..accessExpired = true
      ..refreshRevoked = true;
    server.state.refresh().ignore();
    await tester.pumpAndSettle();
    expect(find.text('궁합 결과'), findsNothing);
    expect(find.text('로그인이 만료됐어요. 다시 로그인해 주세요'), findsOneWidget);
  });

  Future<void> openAccount(WidgetTester tester) async {
    await tester.tap(find.byTooltip('내 계정'));
    await tester.pumpAndSettle();
    expect(find.text(FakeServer.email), findsOneWidget);
  }

  Future<void> openWithdraw(WidgetTester tester) async {
    await pumpApp(tester);
    await openAccount(tester);
    await tester.tap(find.text('회원 탈퇴'));
    await tester.pumpAndSettle();
  }

  testWidgets('비밀번호가 틀리면 로그아웃하지 않고 알려주고, 맞으면 탈퇴한다', (tester) async {
    await openWithdraw(tester);
    expect(find.textContaining('등록한 관계 3개'), findsOneWidget);
    expect(find.text('구독을 먼저 해지해 주세요'), findsNothing);

    await tester.tap(find.text('탈퇴하기'));
    await tester.pumpAndSettle();
    expect(find.text('비밀번호를 입력해 주세요'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.tap(find.text('탈퇴하기'));
    await tester.pumpAndSettle();
    expect(find.text('비밀번호가 맞지 않아요'), findsOneWidget);
    expect(server.store.tokens, isNotNull);
    expect(server.withdrawn, isFalse);

    await tester.enterText(find.byType(TextField), FakeServer.password);
    await tester.tap(find.text('탈퇴하기'));
    await tester.pumpAndSettle();
    expect(server.withdrawn, isTrue);
    expect(server.store.tokens, isNull);
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text('탈퇴가 끝났어요. 그동안 고마웠어요'), findsOneWidget);
  });

  testWidgets('구독 중이면 스토어에서 먼저 해지하라고 알려준다', (tester) async {
    server.premium = true;
    await openWithdraw(tester);
    expect(find.text('구독을 먼저 해지해 주세요'), findsOneWidget);
    expect(find.text('구독 관리 열기'), findsOneWidget);
  });

  testWidgets('로그아웃하면 로그인 화면으로 간다', (tester) async {
    await pumpApp(tester);
    await openAccount(tester);
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '로그아웃'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(server.store.tokens, isNull);
  });
}

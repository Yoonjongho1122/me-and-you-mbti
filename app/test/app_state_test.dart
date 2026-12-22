import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/api/api_client.dart';
import 'package:me_and_you_mbti/models/relationship.dart';
import 'package:me_and_you_mbti/state/app_state.dart';

import 'fake_server.dart';

void main() {
  late FakeServer server;
  late AppState state;

  setUp(() {
    server = FakeServer();
    state = server.state;
  });

  test('저장된 로그인이 없으면 로그인 화면', () async {
    await state.start();
    expect(state.status, SessionStatus.signedOut);
  });

  test('저장된 로그인이 있으면 내 정보와 관계를 받는다', () async {
    server.signIn();
    await state.start();
    expect(state.status, SessionStatus.signedIn);
    expect(state.nickname, '종호');
    expect(state.relations.map((r) => r.nickname), ['썸남', '베프', '팀장님']);
    expect(state.compatLeftToday, 1);
  });

  test('켤 때 서버에 못 닿으면 로그아웃하지 않고 다시 시도할 수 있다', () async {
    server
      ..signIn()
      ..offline = true;
    await state.start();
    expect(state.status, SessionStatus.offline);

    server.offline = false;
    await state.start();
    expect(state.status, SessionStatus.signedIn);
  });

  test('쓰는 중에 로그인이 만료되면 데이터를 비우고 로그인 화면으로', () async {
    server.signIn();
    await state.start();
    server
      ..accessExpired = true
      ..refreshRevoked = true;

    await expectLater(state.refresh(), throwsA(isA<ApiException>()));

    expect(state.status, SessionStatus.signedOut);
    expect(state.relations, isEmpty);
    expect(state.notice, contains('만료'));
  });

  test('궁합을 열면 남은 횟수와 목록 점수가 바뀐다', () async {
    server.signIn();
    await state.start();

    await state.openCompat(state.relations.first);

    expect(state.compatLeftToday, 0);
    expect(state.relations.first.seen!.score, 60);
    expect(state.relations.last.seen, isNull);
  });

  test('내 MBTI를 바꾸면 전에 본 점수를 숨긴다', () async {
    server.signIn();
    await state.start();
    await state.openCompat(state.relations.first);

    await state.setMyMbti('INTJ');

    expect(state.myMbti, 'INTJ');
    expect(state.relations.first.seen, isNull);
  });

  test('관계를 수정하면 목록이 바뀌고, 별명만 바꾸면 본 점수는 남는다', () async {
    server.signIn();
    await state.start();
    final first = state.relations.first;
    await state.openCompat(first);

    await state.updateRelation(first, nickname: ' 남친 ', type: first.type, mbti: first.mbti);
    expect(state.relations.first.nickname, '남친');
    expect(state.relations.first.seen!.score, 60);

    await state.updateRelation(first, nickname: '남친', type: first.type, mbti: 'INTJ');
    expect(state.relations.first.seen, isNull);
  });

  test('다른 기기에서 이미 지운 관계를 지워도 목록에서 사라진다', () async {
    server.signIn();
    await state.start();
    server.relations.removeAt(0);

    await state.deleteRelation(state.relations.first);

    expect(state.relations.map((r) => r.nickname), ['베프', '팀장님']);
  });

  test('늦게 도착한 새로고침이 방금 추가한 관계를 지우지 않는다', () async {
    server.signIn();
    await state.start();

    final slow = state.refresh();
    // 새로고침 요청이 먼저 나간 뒤, 답이 오기 전에 관계가 추가된 상황.
    final added = state.addRelation(nickname: ' 동기 ', type: RelationType.work, mbti: 'ESFP');
    await Future.wait([slow, added]);

    expect(state.relations.map((r) => r.nickname), contains('동기'));
  });
}

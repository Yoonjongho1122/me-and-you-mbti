import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/models/relationship.dart';
import 'package:me_and_you_mbti/state/app_state.dart';

void main() {
  late DateTime now;
  late AppState state;

  setUp(() {
    now = DateTime(2026, 12, 21, 10);
    state = AppState.withSamples(clock: () => now);
  });

  group('궁합 보기 횟수', () {
    test('무료는 하루 1개', () {
      expect(state.recordCompatView('r1'), isTrue);
      expect(state.compatLeftToday, 0);
      expect(state.recordCompatView('r2'), isFalse);
    });

    test('같은 관계를 다시 보는 건 개수를 더 쓰지 않는다', () {
      state.recordCompatView('r1');
      expect(state.recordCompatView('r1'), isTrue);
    });

    test('이미 본 궁합은 다음 날에도 개수 없이 다시 볼 수 있다', () {
      state.recordCompatView('r1');
      now = DateTime(2026, 12, 22, 9);
      expect(state.recordCompatView('r1'), isTrue);
      expect(state.compatLeftToday, 1);
      expect(state.hasSeenCompat('r1'), isTrue);
      expect(state.hasSeenCompat('r2'), isFalse);
    });

    test('다음 날이 되면 다시 1개', () {
      state.recordCompatView('r1');
      now = DateTime(2026, 12, 22, 0, 1);
      expect(state.compatLeftToday, 1);
      expect(state.recordCompatView('r2'), isTrue);
    });

    test('프리미엄은 하루 20개', () {
      state.setPremium(true);
      for (var i = 0; i < 20; i++) {
        final r = state.addRelation(
          nickname: '친구$i',
          type: RelationType.friend,
          mbti: 'INTJ',
        );
        expect(state.recordCompatView(r.id), isTrue, reason: '${i + 1}번째');
      }
      expect(state.compatLeftToday, 0);
      expect(state.recordCompatView('r1'), isFalse);
    });
  });

  group('AI 상담', () {
    test('무료는 상담 불가', () {
      expect(state.canConsult, isFalse);
      expect(state.useConsult(), isFalse);
    });

    test('프리미엄은 월 100회', () {
      state.setPremium(true);
      for (var i = 0; i < 100; i++) {
        expect(state.useConsult(), isTrue);
      }
      expect(state.useConsult(), isFalse);

      now = DateTime(2027, 1, 1);
      expect(state.consultLeftThisMonth, 100);
    });
  });

  test('관계 추가 시 별명 앞뒤 공백을 없앤다', () {
    final r = state.addRelation(
      nickname: '  동기  ',
      type: RelationType.work,
      mbti: 'ESFP',
    );
    expect(r.nickname, '동기');
    expect(state.relations, hasLength(4));
  });
}

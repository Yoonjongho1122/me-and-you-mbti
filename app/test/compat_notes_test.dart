import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/models/compatibility.dart';
import 'package:me_and_you_mbti/screens/compat_screen.dart';

void main() {
  Compatibility compat({required bool sn, required bool ei, required bool jp}) => Compatibility(
        score: 60,
        tier: Tier.gold,
        axes: [
          AxisScore(axis: 'S/N', same: sn, score: 0, max: 40),
          AxisScore(axis: 'E/I', same: ei, score: 25, max: 25),
          AxisScore(axis: 'J/P', same: jp, score: 25, max: 25),
          const AxisScore(axis: 'T/F', same: true, score: 10, max: 10),
        ],
      );

  test('S/N이 같으면 대화가 잘 통하는 점을 먼저 말한다', () {
    expect(compatNotes(compat(sn: true, ei: false, jp: false)).$1, contains('대화가 잘 통해요'));
  });

  test('S/N이 다르면 그 차이를 부딪히는 점으로 말한다', () {
    expect(compatNotes(compat(sn: false, ei: false, jp: false)).$2, contains('사실과 큰 그림'));
  });
}

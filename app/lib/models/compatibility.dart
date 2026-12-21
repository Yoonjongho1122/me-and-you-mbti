/// 궁합 점수 규칙 (docs/screens.md, 궁합 티어 프로토타입 기준).
///
/// - S/N 같으면 40, 다르면 0
/// - E/I 다르면 25, 같으면 15
/// - J/P 다르면 25, 같으면 15
/// - T/F 항상 10
///
/// 지금은 화면 확인용으로 앱에서 계산한다.
/// 백엔드가 생기면 서버(DB 조회) 결과로 바꾼다.
library;

enum Tier {
  challenger('챌린저', 95),
  diamond('다이아', 85),
  platinum('플래티넘', 75),
  gold('골드', 60),
  silver('실버', 50),
  bronze('브론즈', 0);

  const Tier(this.label, this.minScore);

  final String label;
  final int minScore;

  static Tier fromScore(int score) =>
      Tier.values.firstWhere((t) => score >= t.minScore);
}

class AxisScore {
  const AxisScore({
    required this.axis,
    required this.name,
    required this.same,
    required this.score,
    required this.max,
  });

  final String axis;
  final String name;
  final bool same;
  final int score;
  final int max;
}

class Compatibility {
  const Compatibility({required this.rows});

  final List<AxisScore> rows;

  int get score => rows.fold(0, (sum, r) => sum + r.score);
  Tier get tier => Tier.fromScore(score);
}

final _mbtiPattern = RegExp(r'^[EI][SN][TF][JP]$');

bool isValidMbti(String value) => _mbtiPattern.hasMatch(value);

Compatibility calculateCompatibility(String me, String other) {
  if (!isValidMbti(me) || !isValidMbti(other)) {
    throw ArgumentError('MBTI는 4글자여야 해요: $me, $other');
  }
  bool same(int i) => me[i] == other[i];

  return Compatibility(rows: [
    AxisScore(
      axis: 'S/N',
      name: '인식 방식',
      same: same(1),
      score: same(1) ? 40 : 0,
      max: 40,
    ),
    AxisScore(
      axis: 'E/I',
      name: '에너지 방향',
      same: same(0),
      score: same(0) ? 15 : 25,
      max: 25,
    ),
    AxisScore(
      axis: 'J/P',
      name: '생활 방식',
      same: same(3),
      score: same(3) ? 15 : 25,
      max: 25,
    ),
    AxisScore(
      axis: 'T/F',
      name: '판단 방식',
      same: same(2),
      score: 10,
      max: 10,
    ),
  ]);
}

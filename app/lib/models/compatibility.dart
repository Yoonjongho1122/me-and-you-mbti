/// 궁합 결과. 점수 계산과 하루 횟수는 서버가 맡고, 앱은 받은 값을 보여주기만 한다.
library;

enum Tier {
  challenger('CHALLENGER', '챌린저'),
  diamond('DIAMOND', '다이아'),
  platinum('PLATINUM', '플래티넘'),
  gold('GOLD', '골드'),
  silver('SILVER', '실버'),
  bronze('BRONZE', '브론즈');

  const Tier(this.code, this.label);

  /// 서버에서 쓰는 값.
  final String code;
  final String label;

  static Tier fromCode(String code) => values.firstWhere((t) => t.code == code);
}

class AxisScore {
  const AxisScore({required this.axis, required this.same, required this.score, required this.max});

  factory AxisScore.fromJson(Map<String, dynamic> json) => AxisScore(
        axis: json['axis'] as String,
        same: json['same'] as bool,
        score: json['score'] as int,
        max: json['max'] as int,
      );

  static const _names = {'S/N': '인식 방식', 'E/I': '에너지 방향', 'J/P': '생활 방식', 'T/F': '판단 방식'};

  final String axis;
  final bool same;
  final int score;
  final int max;

  String get name => _names[axis] ?? axis;
}

class Compatibility {
  const Compatibility({required this.score, required this.tier, required this.axes});

  factory Compatibility.fromJson(Map<String, dynamic> json) => Compatibility(
        score: json['score'] as int,
        tier: Tier.fromCode(json['tier'] as String),
        axes: [for (final a in json['axes'] as List) AxisScore.fromJson(a)],
      );

  final int score;
  final Tier tier;
  final List<AxisScore> axes;
}

/// 관계 목록에 보여줄 요약.
class SeenCompat {
  const SeenCompat({required this.score, required this.tier});

  factory SeenCompat.fromJson(Map<String, dynamic> json) =>
      SeenCompat(score: json['score'] as int, tier: Tier.fromCode(json['tier'] as String));

  final int score;
  final Tier tier;
}

/// 오늘 궁합 횟수.
class CompatUsage {
  const CompatUsage({required this.perDay, required this.left});

  factory CompatUsage.fromJson(Map<String, dynamic> json) =>
      CompatUsage(perDay: json['perDay'] as int, left: json['left'] as int);

  final int perDay;
  final int left;
}

/// 궁합을 열었을 때 받는 전체 결과.
class CompatResult {
  const CompatResult({required this.myMbti, required this.compatibility, required this.usage});

  factory CompatResult.fromJson(Map<String, dynamic> json) => CompatResult(
        myMbti: json['myMbti'] as String,
        compatibility: Compatibility.fromJson(json['compatibility']),
        usage: CompatUsage.fromJson(json['usage']),
      );

  final String myMbti;
  final Compatibility compatibility;
  final CompatUsage usage;
}

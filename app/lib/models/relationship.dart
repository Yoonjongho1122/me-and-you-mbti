import 'compatibility.dart';

enum RelationType {
  love('LOVE', '연애'),
  friend('FRIEND', '친구'),
  work('WORK', '직장');

  const RelationType(this.code, this.label);

  /// 서버에서 쓰는 값.
  final String code;
  final String label;

  static RelationType fromCode(String code) => values.firstWhere((t) => t.code == code);
}

class Relationship {
  const Relationship({
    required this.id,
    required this.nickname,
    required this.type,
    required this.mbti,
    this.seen,
  });

  factory Relationship.fromJson(Map<String, dynamic> json) {
    final seen = json['compatibility'] as Map<String, dynamic>?;
    return Relationship(
      id: json['id'] as int,
      nickname: json['nickname'] as String,
      type: RelationType.fromCode(json['type'] as String),
      mbti: json['mbti'] as String,
      seen: seen == null ? null : SeenCompat.fromJson(seen),
    );
  }

  final int id;

  /// 실명 대신 별명을 쓴다.
  final String nickname;
  final RelationType type;
  final String mbti;

  /// 이미 본 궁합. 안 봤으면 null이라 결과를 숨긴다.
  final SeenCompat? seen;

  Relationship withSeen(SeenCompat? seen) =>
      Relationship(id: id, nickname: nickname, type: type, mbti: mbti, seen: seen);
}

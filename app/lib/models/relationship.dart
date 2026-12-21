enum RelationType {
  love('연애'),
  friend('친구'),
  work('직장');

  const RelationType(this.label);

  final String label;
}

class Relationship {
  const Relationship({
    required this.id,
    required this.nickname,
    required this.type,
    required this.mbti,
  });

  final String id;

  /// 실명 대신 별명을 쓴다.
  final String nickname;
  final RelationType type;
  final String mbti;
}

class Member {
  const Member({required this.nickname, required this.mbti, required this.premium});

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        nickname: json['nickname'] as String,
        mbti: json['mbti'] as String?,
        premium: json['premium'] as bool,
      );

  final String nickname;

  /// 가입할 때 안 골랐으면 null.
  final String? mbti;
  final bool premium;
}

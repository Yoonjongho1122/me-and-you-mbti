class Member {
  const Member({required this.email, required this.nickname, required this.mbti, required this.premium, required this.appUserId});

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        email: json['email'] as String,
        nickname: json['nickname'] as String,
        mbti: json['mbti'] as String?,
        premium: json['premium'] as bool,
        appUserId: json['appUserId'] as String,
      );

  final String email;
  final String nickname;

  /// 가입할 때 안 골랐으면 null.
  final String? mbti;
  final bool premium;

  /// 결제 서비스에서 나를 가리키는 임의 ID.
  final String appUserId;
}

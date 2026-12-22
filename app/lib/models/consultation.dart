/// AI 상담 답변.
class Consultation {
  const Consultation({
    required this.summary,
    required this.otherSide,
    required this.action,
    required this.replies,
  });

  factory Consultation.fromJson(Map<String, dynamic> json) => Consultation(
        summary: json['summary'] as String,
        otherSide: json['otherSide'] as String,
        action: json['action'] as String,
        replies: (json['replies'] as List).cast<String>(),
      );

  final String summary;
  final String otherSide;
  final String action;
  final List<String> replies;
}

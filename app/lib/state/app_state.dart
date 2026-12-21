import 'package:flutter/widgets.dart';

import '../models/compatibility.dart';
import '../models/relationship.dart';

/// 요금 규칙 (docs/screens.md, 12/21 결정)
/// - 궁합 보기: 무료 하루 1개, 프리미엄 하루 20개
/// - AI 상담: 프리미엄만, 월 100회
class Limits {
  static const freeCompatPerDay = 1;
  static const premiumCompatPerDay = 20;
  static const premiumConsultPerMonth = 100;
}

/// 서버가 생기기 전까지 쓰는 메모리 상태.
/// 실제 횟수 제한은 나중에 백엔드(usage_histories)가 맡는다.
class AppState extends ChangeNotifier {
  AppState({DateTime Function()? clock, List<Relationship>? relations})
      : _clock = clock ?? DateTime.now,
        // const 리스트가 들어와도 추가할 수 있게 복사한다.
        _relations = [...?relations];

  /// 화면 확인용 예시 관계 3개.
  factory AppState.withSamples({DateTime Function()? clock}) => AppState(
        clock: clock,
        relations: const [
          Relationship(id: 'r1', nickname: '썸남', type: RelationType.love, mbti: 'ISFJ'),
          Relationship(id: 'r2', nickname: '베프', type: RelationType.friend, mbti: 'INFP'),
          Relationship(id: 'r3', nickname: '팀장님', type: RelationType.work, mbti: 'ESTJ'),
        ],
      );

  final DateTime Function() _clock;
  final List<Relationship> _relations;
  int _nextId = 100;

  String _myMbti = 'ENFP';
  bool _isPremium = false;

  String get myMbti => _myMbti;

  void setMyMbti(String value) {
    if (!isValidMbti(value)) throw ArgumentError('MBTI는 4글자여야 해요: $value');
    if (_myMbti == value) return;
    _myMbti = value;
    notifyListeners();
  }

  /// 오늘 새로 궁합을 연 관계 id (하루 한도 계산용).
  final Set<String> _compatViewedToday = {};

  /// 한 번이라도 궁합을 본 관계 id. 이미 본 결과는 언제든 다시 볼 수 있다.
  final Set<String> _compatSeen = {};
  String _compatDay = '';

  int _consultsThisMonth = 0;
  String _consultMonth = '';

  List<Relationship> get relations => List.unmodifiable(_relations);
  bool get isPremium => _isPremium;

  Relationship? findRelation(String id) {
    for (final r in _relations) {
      if (r.id == id) return r;
    }
    return null;
  }

  Compatibility compatibilityWith(Relationship r) =>
      calculateCompatibility(myMbti, r.mbti);

  Relationship addRelation({
    required String nickname,
    required RelationType type,
    required String mbti,
  }) {
    final r = Relationship(
      id: 'r${_nextId++}',
      nickname: nickname.trim(),
      type: type,
      mbti: mbti,
    );
    _relations.add(r);
    notifyListeners();
    return r;
  }

  // ---- 궁합 보기 횟수 ----

  bool hasSeenCompat(String relationId) => _compatSeen.contains(relationId);

  int get compatPerDay =>
      _isPremium ? Limits.premiumCompatPerDay : Limits.freeCompatPerDay;

  int get compatLeftToday {
    _rollDay();
    return (compatPerDay - _compatViewedToday.length).clamp(0, compatPerDay);
  }

  bool canViewCompat(String relationId) {
    _rollDay();
    return _compatSeen.contains(relationId) ||
        _compatViewedToday.length < compatPerDay;
  }

  /// 궁합을 열 때 부른다. 오늘 한도를 넘으면 false.
  bool recordCompatView(String relationId) {
    if (!canViewCompat(relationId)) return false;
    if (_compatSeen.add(relationId)) {
      _compatViewedToday.add(relationId);
      notifyListeners();
    }
    return true;
  }

  // ---- AI 상담 횟수 ----

  int get consultLeftThisMonth {
    if (!_isPremium) return 0;
    _rollMonth();
    return Limits.premiumConsultPerMonth - _consultsThisMonth;
  }

  bool get canConsult => consultLeftThisMonth > 0;

  bool useConsult() {
    if (!canConsult) return false;
    _consultsThisMonth++;
    notifyListeners();
    return true;
  }

  // ---- 구독 (지금은 가짜. 7주차에 RevenueCat으로 바꾼다) ----

  void setPremium(bool value) {
    if (_isPremium == value) return;
    _isPremium = value;
    notifyListeners();
  }

  void _rollDay() {
    final now = _clock();
    final key = '${now.year}-${now.month}-${now.day}';
    if (key != _compatDay) {
      _compatDay = key;
      _compatViewedToday.clear();
    }
  }

  void _rollMonth() {
    final now = _clock();
    final key = '${now.year}-${now.month}';
    if (key != _consultMonth) {
      _consultMonth = key;
      _consultsThisMonth = 0;
    }
  }
}

/// 위젯 트리 어디서나 AppScope.of(context)로 상태를 읽는다.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// build에서 쓴다. 상태가 바뀌면 다시 그린다.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// 버튼 콜백 같은 build 밖에서 쓴다. 구독하지 않는다.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

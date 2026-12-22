import 'package:flutter/widgets.dart';

import '../api/api_client.dart';
import '../api/app_api.dart';
import '../billing/billing.dart';
import '../models/compatibility.dart';
import '../models/consultation.dart';
import '../models/member.dart';
import '../models/relationship.dart';

/// 화면 문구에 쓰는 요금 규칙 (docs/screens.md). 실제 제한은 서버가 한다.
class Limits {
  static const freeCompatPerDay = 1;
  static const premiumCompatPerDay = 20;
}

enum SessionStatus {
  /// 앱을 켜고 저장된 로그인을 확인하는 중.
  loading,
  signedOut,
  signedIn,

  /// 로그인은 돼 있는데 서버에 닿지 못했다.
  offline,
}

/// 서버에서 받은 내 정보, 관계, 궁합 횟수를 들고 화면에 알린다.
class AppState extends ChangeNotifier {
  AppState(this._api, {this._billing = const NoBilling()}) {
    _api.client.onSessionExpired =
        () => _signOut(notice: const ApiException.sessionExpired().message);
  }

  final AppApi _api;
  final Billing _billing;

  SessionStatus _status = SessionStatus.loading;
  String? _notice;
  Member? _me;
  List<Relationship> _relations = const [];
  CompatUsage _usage = const CompatUsage(perDay: 0, left: 0);

  /// 로그인이 바뀌거나 내가 뭔가를 고칠 때마다 올린다.
  /// 그 전에 보낸 새로고침이 늦게 도착해 새 값을 덮는 것을 막는다.
  int _revision = 0;

  SessionStatus get status => _status;

  /// 로그인 화면에 보여줄 안내 (예: 로그인 만료).
  String? get notice => _notice;
  String get nickname => _me?.nickname ?? '';
  String get email => _me?.email ?? '';
  String? get myMbti => _me?.mbti;
  bool get isPremium => _me?.premium ?? false;
  List<Relationship> get relations => _relations;
  int get compatLeftToday => _usage.left;

  /// 프리미엄이면 횟수 제한 없이 쓸 수 있다.
  bool get canConsult => isPremium;

  // ---- 로그인 ----

  /// 앱을 켤 때 부른다. 저장된 로그인이 있으면 이어서 쓴다.
  Future<void> start() async {
    _setStatus(SessionStatus.loading);
    if (await _api.client.restore()) {
      await _enter();
    } else {
      _setStatus(SessionStatus.signedOut);
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _api.login(email: email, password: password);
    await _enter();
  }

  Future<void> signup({
    required String email,
    required String password,
    required String nickname,
    required String mbti,
  }) async {
    await _api.signup(email: email, password: password, nickname: nickname, mbti: mbti);
    await _enter();
  }

  Future<void> logout() async {
    final done = _api.client.logout();
    _signOut();
    await done;
  }

  /// 비밀번호가 틀리면 code가 WRONG_PASSWORD인 ApiException.
  Future<void> withdraw(String password) async {
    await _api.withdraw(password);
    final done = _api.client.logout();
    _signOut(notice: '탈퇴가 끝났어요. 그동안 고마웠어요');
    await done;
  }

  Future<void> _enter() async {
    _notice = null;
    try {
      await refresh();
      _setStatus(SessionStatus.signedIn);
    } on ApiException catch (e) {
      // 만료는 onSessionExpired가 이미 로그인 화면으로 보냈다.
      if (e.status != 401) _setStatus(SessionStatus.offline);
    }
  }

  void _signOut({String? notice}) {
    _revision++;
    _me = null;
    _relations = const [];
    _notice = notice;
    _setStatus(SessionStatus.signedOut);
  }

  void _setStatus(SessionStatus value) {
    _status = value;
    notifyListeners();
  }

  // ---- 데이터 ----

  /// 내 정보, 관계, 남은 횟수를 다시 받는다.
  Future<void> refresh() async {
    final revision = _revision;
    final (me, relations, usage) = await _loadAll();
    if (revision != _revision) return;
    _me = me;
    _relations = relations;
    _usage = usage;
    notifyListeners();
  }

  Future<(Member, List<Relationship>, CompatUsage)> _loadAll() async {
    final results = await Future.wait<Object>([_api.me(), _api.relationships(), _api.compatUsage()]);
    return (results[0] as Member, results[1] as List<Relationship>, results[2] as CompatUsage);
  }

  Future<void> setMyMbti(String mbti) async {
    if (mbti == myMbti) return;
    _me = await _api.changeMbti(mbti);
    _revision++;
    // 내 MBTI가 바뀌면 전에 본 점수는 맞지 않는다.
    _relations = [for (final r in _relations) r.withSeen(null)];
    notifyListeners();
    try {
      await refresh();
    } on ApiException {
      // 변경은 저장됐다. 목록은 다음 새로고침 때 맞춰진다.
    }
  }

  Future<Relationship> addRelation({
    required String nickname,
    required RelationType type,
    required String mbti,
  }) async {
    final added = await _api.addRelationship(nickname: nickname.trim(), type: type, mbti: mbti);
    _revision++;
    _relations = [..._relations, added];
    notifyListeners();
    return added;
  }

  /// 상대 MBTI가 바뀌면 서버가 새 조합으로 보고, 안 봤으면 점수 없이 돌려준다.
  Future<void> updateRelation(
    Relationship relation, {
    required String nickname,
    required RelationType type,
    required String mbti,
  }) async {
    final updated =
        await _api.updateRelationship(relation.id, nickname: nickname.trim(), type: type, mbti: mbti);
    _revision++;
    _relations = [for (final r in _relations) r.id == updated.id ? updated : r];
    notifyListeners();
  }

  Future<void> deleteRelation(Relationship relation) async {
    try {
      await _api.deleteRelationship(relation.id);
    } on ApiException catch (e) {
      // 다른 기기에서 이미 지웠으면 지워진 것으로 본다.
      if (e.code != 'RELATIONSHIP_NOT_FOUND') rethrow;
    }
    _revision++;
    _relations = [for (final r in _relations) if (r.id != relation.id) r];
    notifyListeners();
  }

  Relationship? findRelation(int id) {
    for (final r in _relations) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// 궁합을 연다. 오늘 한도를 넘으면 code가 COMPAT_LIMIT_REACHED인 ApiException.
  Future<CompatResult> openCompat(Relationship relation) async {
    final result = await _api.openCompat(relation.id);
    final c = result.compatibility;
    _revision++;
    _usage = result.usage;
    _relations = [
      for (final r in _relations)
        r.id == relation.id ? r.withSeen(SeenCompat(score: c.score, tier: c.tier)) : r,
    ];
    notifyListeners();
    return result;
  }

  Future<Consultation> consult(Relationship relation, String situation) =>
      _api.consult(relation.id, situation);

  // ---- 구독 ----

  Future<String?> monthlyPrice() async {
    final me = _me;
    return me == null ? null : _billing.monthlyPrice(me.appUserId);
  }

  /// 프리미엄이 켜지면 true, 사용자가 결제창을 닫으면 false.
  Future<bool> subscribe() async {
    if (!await _billing.buyMonthly(_me!.appUserId)) return false;
    try {
      await _syncPremium();
    } on ApiException {
      // 돈은 나갔는데 서버 확인만 실패했다. 아래에서 안내한다.
    }
    if (!isPremium) {
      throw const BillingException('결제는 끝났는데 반영이 늦어지고 있어요. 잠시 뒤 구매 복원을 눌러 주세요');
    }
    return true;
  }

  /// 복원할 구독이 있으면 true.
  Future<bool> restorePurchase() async {
    await _billing.restore(_me!.appUserId);
    await _syncPremium();
    return isPremium;
  }

  Future<void> _syncPremium() async {
    await _api.syncSubscription();
    _revision++;
    await refresh();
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

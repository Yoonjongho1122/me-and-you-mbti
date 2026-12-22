import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:me_and_you_mbti/api/api_client.dart';
import 'package:me_and_you_mbti/api/app_api.dart';
import 'package:me_and_you_mbti/api/token_store.dart';
import 'package:me_and_you_mbti/billing/billing.dart';
import 'package:me_and_you_mbti/state/app_state.dart';

/// 백엔드와 같은 주소와 JSON 형식으로 답하는 가짜 서버. 회원은 한 명뿐이다.
class FakeServer {
  static const email = 'a@example.com';
  static const password = 'password1';

  bool offline = false;
  bool premium = false;
  bool aiDown = false;

  /// 결제 서비스가 알고 있는 구독 상태. 동기화해야 premium에 반영된다.
  bool paid = false;
  bool syncDown = false;
  bool withdrawn = false;

  /// 결제 키 없이 만든 앱처럼 동작한다.
  bool noBilling = false;
  String mbti = 'ENFP';
  int usedToday = 0;
  int refreshCount = 0;

  /// 지금 유효한 토큰 번호. 재발급하면 오른다.
  int tokenNo = 1;
  bool refreshRevoked = false;

  /// 액세스 토큰만 만료시킨다.
  bool accessExpired = false;

  final requests = <String>[];
  final relations = <Map<String, dynamic>>[
    {'id': 1, 'nickname': '썸남', 'type': 'LOVE', 'mbti': 'ISFJ', 'compatibility': null},
    {'id': 2, 'nickname': '베프', 'type': 'FRIEND', 'mbti': 'INFP', 'compatibility': null},
    {'id': 3, 'nickname': '팀장님', 'type': 'WORK', 'mbti': 'ESTJ', 'compatibility': null},
  ];

  int get _perDay => premium ? 20 : 1;

  late final store = MemoryTokenStore();
  late final client = ApiClient(baseUrl: 'http://test', store: store, httpClient: MockClient(_handle));
  late final billing = FakeBilling(this);
  late final state = AppState(AppApi(client), billing: noBilling ? const NoBilling() : billing);

  /// 이미 로그인한 상태로 앱을 켠 것처럼 만든다.
  void signIn() => store.tokens = Tokens(access: 'access-$tokenNo', refresh: 'refresh-$tokenNo');

  Map<String, dynamic> get _tokens =>
      {'accessToken': 'access-$tokenNo', 'refreshToken': 'refresh-$tokenNo', 'expiresIn': 1800};

  Map<String, dynamic> get _usage =>
      {'perDay': _perDay, 'used': usedToday, 'left': (_perDay - usedToday).clamp(0, _perDay)};

  static http.Response _json(int status, Object? body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  static http.Response _problem(int status, String code, String detail) =>
      _json(status, {'status': status, 'code': code, 'detail': detail});

  Future<http.Response> _handle(http.Request req) async {
    // 진짜 네트워크처럼 답이 바로 오지 않게 한다.
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (offline) throw http.ClientException('offline');
    final path = req.url.path.replaceFirst('/api/v1', '');
    requests.add('${req.method} $path');
    final body = req.body.isEmpty ? const <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;

    switch (path) {
      case '/auth/signup':
        if (body['email'] == email) return _problem(409, 'DUPLICATE_EMAIL', '이미 가입한 이메일이에요');
        mbti = body['mbti'] as String;
        relations.clear();
        return _json(201, _tokens);
      case '/auth/login':
        return body['email'] == email && body['password'] == password
            ? _json(200, _tokens)
            : _problem(401, 'INVALID_CREDENTIALS', '이메일 또는 비밀번호가 맞지 않아요');
      case '/auth/refresh':
        refreshCount++;
        if (refreshRevoked || body['refreshToken'] != 'refresh-$tokenNo') {
          return _problem(401, 'INVALID_REFRESH_TOKEN', '다시 로그인해 주세요');
        }
        tokenNo++;
        accessExpired = false;
        return _json(200, _tokens);
      case '/auth/logout':
        return http.Response('', 204);
    }

    // Spring Security의 401은 본문이 비어 있다.
    if (accessExpired || req.headers['Authorization'] != 'Bearer access-$tokenNo') return http.Response('', 401);

    if (path == '/members/me/withdraw') {
      if (body['password'] != password) return _problem(403, 'WRONG_PASSWORD', '비밀번호가 맞지 않아요');
      withdrawn = true;
      return http.Response('', 204);
    }
    if (path == '/members/me/mbti') {
      mbti = body['mbti'] as String;
      for (final r in relations) {
        r['compatibility'] = null;
      }
    }
    if (path.startsWith('/members/me')) {
      return _json(200, {'id': 1, 'email': email, 'nickname': '종호', 'mbti': mbti, 'premium': premium, 'appUserId': 'user-1'});
    }
    if (path == '/subscription/sync') {
      if (syncDown) return _problem(503, 'SUBSCRIPTION_UNAVAILABLE', '구독 상태를 확인하지 못했어요');
      premium = paid;
      return _json(200, {'premium': premium, 'premiumUntil': null});
    }
    if (path == '/compatibility/usage') return _json(200, _usage);
    if (path == '/relationships') {
      if (req.method == 'GET') return _json(200, relations);
      final added = {...body, 'id': 100 + relations.length, 'compatibility': null};
      relations.add(added);
      return _json(201, added);
    }

    final id = RegExp(r'^/relationships/(\d+)$').firstMatch(path)?.group(1);
    if (id != null) {
      final index = relations.indexWhere((r) => '${r['id']}' == id);
      if (index < 0) return _problem(404, 'RELATIONSHIP_NOT_FOUND', '관계를 찾을 수 없어요');
      if (req.method == 'DELETE') {
        relations.removeAt(index);
        return http.Response('', 204);
      }
      final old = relations[index];
      relations[index] = {
        ...old,
        ...body,
        'compatibility': old['mbti'] == body['mbti'] ? old['compatibility'] : null,
      };
      return _json(200, relations[index]);
    }

    final relation = relations.firstWhere((r) => path.startsWith('/relationships/${r['id']}/'));
    if (path.endsWith('/compatibility')) {
      if (relation['compatibility'] == null) {
        if (usedToday >= _perDay) return _problem(429, 'COMPAT_LIMIT_REACHED', '오늘 궁합을 다 봤어요');
        usedToday++;
        relation['compatibility'] = {'score': 60, 'tier': 'GOLD'};
      }
      return _json(200, {
        'myMbti': mbti,
        'otherMbti': relation['mbti'],
        'compatibility': {
          'score': 60,
          'tier': 'GOLD',
          'axes': [
            {'axis': 'S/N', 'same': false, 'score': 0, 'max': 40},
            {'axis': 'E/I', 'same': false, 'score': 25, 'max': 25},
            {'axis': 'J/P', 'same': false, 'score': 25, 'max': 25},
            {'axis': 'T/F', 'same': true, 'score': 10, 'max': 10},
          ],
        },
        'usage': _usage,
      });
    }
    if (!premium) return _problem(403, 'PREMIUM_REQUIRED', 'AI 상담은 프리미엄 전용이에요');
    if (aiDown) return _problem(503, 'AI_UNAVAILABLE', '지금은 답변을 만들지 못했어요');
    return _json(200, {
      'summary': '받은 상황: ${body['situation']}',
      'otherSide': '바쁠 수도 있어요',
      'action': '짧게 안부를 물어보세요',
      'replies': ['하나', '둘', '셋'],
    });
  }
}

/// 스토어 결제창을 대신한다.
class FakeBilling implements Billing {
  FakeBilling(this._server);

  final FakeServer _server;
  bool cancel = false;
  BillingException? error;
  final buyers = <String>[];

  @override
  Future<String?> monthlyPrice(String appUserId) async => '₩1,900';

  @override
  Future<bool> buyMonthly(String appUserId) async {
    buyers.add(appUserId);
    if (error case final e?) throw e;
    if (cancel) return false;
    _server.paid = true;
    return true;
  }

  @override
  Future<void> restore(String appUserId) async {}
}

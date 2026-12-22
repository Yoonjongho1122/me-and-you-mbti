import 'dart:convert';

import 'package:http/http.dart' as http;

import 'token_store.dart';

/// 서버가 준 오류. message는 화면에 그대로 보여줄 수 있는 문장이다.
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message);

  /// 서버에 닿지 못한 경우. 로그아웃하지 않고 다시 시도하게 한다.
  const ApiException.network()
      : this(0, 'NETWORK', '서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요');

  const ApiException.sessionExpired()
      : this(401, 'SESSION_EXPIRED', '로그인이 만료됐어요. 다시 로그인해 주세요');

  final int status;
  final String code;
  final String message;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// 서버 호출. 액세스 토큰이 만료되면 한 번 재발급받고 다시 보낸다.
class ApiClient {
  ApiClient({required this.baseUrl, required this._store, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const defaultTimeout = Duration(seconds: 15);

  final String baseUrl;
  final TokenStore _store;
  final http.Client _http;

  Tokens? _tokens;
  Future<void>? _refreshing;

  /// 재발급도 안 돼서 다시 로그인해야 할 때 불린다.
  void Function()? onSessionExpired;

  /// 저장된 로그인이 있으면 불러온다.
  Future<bool> restore() async {
    _tokens = await _store.read();
    return _tokens != null;
  }

  /// 로그인하지 않고 부르는 API(가입, 로그인)로 토큰을 받는다.
  Future<void> authenticate(String path, Map<String, dynamic> body) async {
    final res = await _exchange('POST', path, body: body);
    await _save(Tokens.fromJson(_decode(res) as Map<String, dynamic>));
  }

  Future<void> logout() async {
    final tokens = _tokens;
    await _save(null);
    if (tokens == null) return;
    try {
      await _exchange('POST', '/api/v1/auth/logout', body: {'refreshToken': tokens.refresh});
    } on ApiException {
      // 서버에 못 닿아도 이 기기에서는 로그아웃된다.
    }
  }

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = defaultTimeout,
  }) async {
    final used = _tokens;
    if (used == null) throw const ApiException.sessionExpired();

    var res = await _exchange(method, path, body: body, accessToken: used.access, timeout: timeout);
    if (res.statusCode == 401) {
      await _renew(used);
      final renewed = _tokens;
      if (renewed == null) throw const ApiException.sessionExpired();
      res = await _exchange(method, path, body: body, accessToken: renewed.access, timeout: timeout);
      if (res.statusCode == 401) {
        await _expire();
        throw const ApiException.sessionExpired();
      }
    }
    return _decode(res);
  }

  /// 리프레시 토큰은 한 번만 쓸 수 있다. 동시에 여러 요청이 401을 받아도 재발급은 한 번만 한다.
  Future<void> _renew(Tokens used) async {
    if (!identical(_tokens, used)) return;
    await (_refreshing ??= _refresh(used).whenComplete(() => _refreshing = null));
  }

  Future<void> _refresh(Tokens used) async {
    final res = await _exchange('POST', '/api/v1/auth/refresh', body: {'refreshToken': used.refresh});
    // 재발급을 기다리는 사이에 로그아웃했으면 버린다.
    if (!identical(_tokens, used)) return;
    if (res.statusCode == 401) {
      await _expire();
      throw const ApiException.sessionExpired();
    }
    await _save(Tokens.fromJson(_decode(res) as Map<String, dynamic>));
  }

  Future<void> _expire() async {
    await _save(null);
    onSessionExpired?.call();
  }

  Future<void> _save(Tokens? tokens) {
    _tokens = tokens;
    return _store.write(tokens);
  }

  Future<http.Response> _exchange(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
    Duration timeout = defaultTimeout,
  }) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    if (accessToken != null) request.headers['Authorization'] = 'Bearer $accessToken';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    try {
      return await _http.send(request).then(http.Response.fromStream).timeout(timeout);
    } on Exception {
      // 연결 실패, 시간 초과, TLS 오류를 모두 같은 안내로 보여준다.
      throw const ApiException.network();
    }
  }

  /// 성공이면 JSON을, 실패면 서버의 ProblemDetail을 ApiException으로 바꾼다.
  static dynamic _decode(http.Response res) {
    // charset이 안 적혀 있어도 한글이 깨지지 않게 직접 UTF-8로 푼다.
    dynamic json;
    try {
      final text = utf8.decode(res.bodyBytes);
      json = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      json = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return json;

    final problem = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    final code = problem['code'];
    // code가 있는 오류만 우리가 쓴 문장이다. 나머지는 영어라서 그대로 보여주지 않는다.
    if (code is String && problem['detail'] is String) {
      throw ApiException(res.statusCode, code, problem['detail'] as String);
    }
    throw ApiException(res.statusCode, 'UNKNOWN', '문제가 생겼어요. 잠시 뒤 다시 시도해 주세요');
  }
}

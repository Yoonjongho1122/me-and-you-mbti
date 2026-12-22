import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Tokens {
  const Tokens({required this.access, required this.refresh});

  factory Tokens.fromJson(Map<String, dynamic> json) => Tokens(
        access: json['accessToken'] as String,
        refresh: json['refreshToken'] as String,
      );

  final String access;
  final String refresh;

  Map<String, dynamic> toJson() => {'accessToken': access, 'refreshToken': refresh};
}

/// 로그인 토큰을 보관한다. 테스트에서는 메모리 구현으로 바꾼다.
abstract interface class TokenStore {
  Future<Tokens?> read();
  Future<void> write(Tokens? tokens);
}

/// iOS 키체인, Android 키스토어에 암호화해서 저장한다.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'auth_tokens';

  final FlutterSecureStorage _storage;

  @override
  Future<Tokens?> read() async {
    try {
      final saved = await _storage.read(key: _key);
      return saved == null ? null : Tokens.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } on PlatformException {
      // 기기를 옮기면 저장소를 못 풀 수 있다. 그때는 다시 로그인하게 한다.
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(Tokens? tokens) => tokens == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.tokens]);

  Tokens? tokens;

  @override
  Future<Tokens?> read() async => tokens;

  @override
  Future<void> write(Tokens? value) async => tokens = value;
}

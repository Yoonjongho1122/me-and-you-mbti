import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/api/api_client.dart';

import 'fake_server.dart';

void main() {
  late FakeServer server;

  setUp(() async {
    server = FakeServer()..signIn();
    await server.client.restore();
  });

  Matcher apiError(String code) => throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

  test('액세스 토큰이 만료되면 재발급받고 다시 보낸다', () async {
    server.accessExpired = true;

    final me = await server.client.send('GET', '/api/v1/members/me');

    expect(me['nickname'], '종호');
    expect(server.store.tokens!.refresh, 'refresh-2');
  });

  test('동시에 여러 요청이 만료돼도 재발급은 한 번만 한다', () async {
    server.accessExpired = true;

    await Future.wait([
      server.client.send('GET', '/api/v1/members/me'),
      server.client.send('GET', '/api/v1/relationships'),
      server.client.send('GET', '/api/v1/compatibility/usage'),
    ]);

    expect(server.refreshCount, 1);
  });

  test('재발급이 거절되면 토큰을 지우고 알린다', () async {
    var expired = 0;
    server.client.onSessionExpired = () => expired++;
    server
      ..accessExpired = true
      ..refreshRevoked = true;

    await expectLater(server.client.send('GET', '/api/v1/members/me'), apiError('SESSION_EXPIRED'));

    expect(expired, 1);
    expect(server.store.tokens, isNull);
  });

  test('인터넷이 끊겨도 로그인은 남아 있다', () async {
    server.offline = true;

    await expectLater(server.client.send('GET', '/api/v1/members/me'), apiError('NETWORK'));

    expect(server.store.tokens, isNotNull);
  });

  test('서버 오류의 한글 문장을 그대로 전달한다', () async {
    await expectLater(
      server.client.send('POST', '/api/v1/relationships/1/consultations', body: {'situation': '상황'}),
      throwsA(isA<ApiException>()
          .having((e) => e.status, 'status', 403)
          .having((e) => e.message, 'message', 'AI 상담은 프리미엄 전용이에요')),
    );
  });

  test('로그아웃하면 서버의 리프레시 토큰도 지운다', () async {
    await server.client.logout();

    expect(server.requests, ['POST /auth/logout']);
    expect(server.store.tokens, isNull);
  });
}

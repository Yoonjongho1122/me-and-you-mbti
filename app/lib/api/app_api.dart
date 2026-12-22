import '../models/compatibility.dart';
import '../models/consultation.dart';
import '../models/member.dart';
import '../models/relationship.dart';
import 'api_client.dart';

/// 화면에서 쓰는 서버 API 모음 (docs/screens.md).
class AppApi {
  AppApi(this.client);

  /// AI는 서버가 30초까지 기다린다. 앱이 먼저 끊지 않게 더 길게 잡는다.
  static const consultTimeout = Duration(seconds: 45);

  final ApiClient client;

  Future<void> signup({
    required String email,
    required String password,
    required String nickname,
    required String mbti,
  }) =>
      client.authenticate('/api/v1/auth/signup', {
        'email': email,
        'password': password,
        'nickname': nickname,
        'mbti': mbti,
      });

  Future<void> login({required String email, required String password}) =>
      client.authenticate('/api/v1/auth/login', {'email': email, 'password': password});

  Future<Member> me() async => Member.fromJson(await client.send('GET', '/api/v1/members/me'));

  Future<Member> changeMbti(String mbti) async =>
      Member.fromJson(await client.send('PATCH', '/api/v1/members/me/mbti', body: {'mbti': mbti}));

  Future<void> withdraw(String password) =>
      client.send('POST', '/api/v1/members/me/withdraw', body: {'password': password});

  Future<List<Relationship>> relationships() async {
    final list = await client.send('GET', '/api/v1/relationships') as List;
    return [for (final r in list) Relationship.fromJson(r)];
  }

  Future<Relationship> addRelationship({
    required String nickname,
    required RelationType type,
    required String mbti,
  }) async =>
      Relationship.fromJson(await client.send('POST', '/api/v1/relationships', body: {
        'nickname': nickname,
        'type': type.code,
        'mbti': mbti,
      }));

  Future<Relationship> updateRelationship(
    int id, {
    required String nickname,
    required RelationType type,
    required String mbti,
  }) async =>
      Relationship.fromJson(await client.send('PUT', '/api/v1/relationships/$id', body: {
        'nickname': nickname,
        'type': type.code,
        'mbti': mbti,
      }));

  Future<void> deleteRelationship(int id) => client.send('DELETE', '/api/v1/relationships/$id');

  /// 구매나 복원 직후 부른다. 서버가 결제 서비스에 물어보고 프리미엄을 맞춘다.
  Future<void> syncSubscription() => client.send('POST', '/api/v1/subscription/sync');

  Future<CompatUsage> compatUsage() async =>
      CompatUsage.fromJson(await client.send('GET', '/api/v1/compatibility/usage'));

  Future<CompatResult> openCompat(int relationshipId) async => CompatResult.fromJson(
      await client.send('POST', '/api/v1/relationships/$relationshipId/compatibility'));

  Future<Consultation> consult(int relationshipId, String situation) async =>
      Consultation.fromJson(await client.send(
        'POST',
        '/api/v1/relationships/$relationshipId/consultations',
        body: {'situation': situation},
        timeout: consultTimeout,
      ));
}

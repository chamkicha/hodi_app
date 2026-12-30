import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hodi_app/core/constants/api.dart';
import 'package:hodi_app/screens/mwenyenyumba/services/mwenyenyumba_access_service.dart';

Map<String, dynamic> fixture() => {
  'success': true,
  'data': {
    'platform_id': 2,
    'user': {'id': 10, 'name': 'Fixture User'},
    'account': {'id': 20, 'uuid': 'fixture-uuid', 'name': 'Fixture Account'},
    'membership': {'role': 'Owner', 'is_owner': true},
    'permissions': {'properties.read': true, 'properties.write': true},
  },
};

void main() {
  test('identity environment and session storage stay paired', () {
    expect(Api.hodiUrl, Api.localAuth
        ? 'http://127.0.0.1:8002/api' : 'https://auth.hodiapp.co.tz/api');
    expect(Api.baseUrl, Api.localAuth
        ? 'http://127.0.0.1:8000/api' : 'https://www.kadijanja.co.tz/api');
    expect(Api.sessionKey('token'), Api.localAuth ? 'hodi_local_token' : 'token');
    expect(Api.sessionKey('hodi_user_profile'),
        Api.localAuth ? 'hodi_local_hodi_user_profile' : 'hodi_user_profile');
  });
  test('local identity mode cannot use a live property API', () {
    final service = MwenyenyumbaAccessService(baseUrl: Api.mwenyenyumbaLiveUrl);
    if (Api.localAuth) {
      expect(() => service.sessionUri, throwsA(isA<MwenyenyumbaAccessException>()));
    } else {
      expect(service.sessionUri.scheme, 'https');
    }
  });
  test('reuses exact shared token and initializes platform 2 with no redirects', () async {
    final service = MwenyenyumbaAccessService(client: MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), '${Api.localAuth ? Api.mwenyenyumbaLocalUrl : Api.mwenyenyumbaLiveUrl}/v1/session');
      expect(request.headers['Authorization'], 'Bearer 10|synthetic-fixture');
      expect(request.followRedirects, false);
      expect(request.body, '{}');
      return http.Response(jsonEncode(fixture()), 200);
    }));
    final result = await service.initialize('10|synthetic-fixture');
    expect(result.accountId, 20);
    expect(result.role, 'Owner');
    expect(result.can('properties.write'), true);
    expect(result.can('unknown.permission'), false);
  });
  test('no shared token never sends a request', () async {
    final service = MwenyenyumbaAccessService(client: MockClient((_) async { fail('unexpected network call'); }));
    await expectLater(service.initialize(null), throwsA(isA<MwenyenyumbaAccessException>().having((e)=>e.status, 'status', 401)));
  });
  for (final status in [401,403,409,429,503,302]) {
    test('HTTP $status does not open the module', () async {
      final service = MwenyenyumbaAccessService(client: MockClient((_) async => http.Response('{"code":"TEST_ERROR"}',status)));
      await expectLater(service.initialize('fixture'), throwsA(isA<MwenyenyumbaAccessException>().having((e)=>e.status,'status',status)));
    });
  }
  test('HTTP URL is refused before sending token', () async {
    final service = MwenyenyumbaAccessService(baseUrl:'http://example.test/api',client: MockClient((_) async { fail('unexpected network call'); }));
    await expectLater(service.initialize('fixture'),throwsA(isA<MwenyenyumbaAccessException>().having((e)=>e.code,'code','INVALID_CONFIG')));
  });
  test('debug localhost uses shared token on port 8001', () async {
    final service = MwenyenyumbaAccessService(
      baseUrl: 'http://127.0.0.1:8001/api',
      client: MockClient((request) async {
        expect(request.url.toString(), 'http://127.0.0.1:8001/api/v1/session');
        expect(request.headers['Authorization'], 'Bearer fixture');
        expect(request.followRedirects, false);
        return http.Response(jsonEncode(fixture()), 200);
      }),
    );
    expect((await service.initialize('fixture')).accountId, 20);
  });
  test('debug HTTP on unexpected port is refused', () {
    final service = MwenyenyumbaAccessService(baseUrl: 'http://127.0.0.1:8002/api');
    expect(() => service.sessionUri, throwsA(isA<MwenyenyumbaAccessException>()));
  });
  test('wrong platform and malformed success response are denied', () async {
    final data = fixture();
    data['data']['platform_id'] = 1;
    for (final body in [jsonEncode(data), '<html>Login</html>']) {
      final service = MwenyenyumbaAccessService(client: MockClient((_) async => http.Response(body,200)));
      await expectLater(service.initialize('fixture'),throwsA(isA<MwenyenyumbaAccessException>().having((e)=>e.code,'code','INVALID_RESPONSE')));
    }
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/appwrite_client_io.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _RealHttp extends HttpOverrides {}

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.path);
  final String path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('HTTPS accepts SameSite=None only after enforcing Secure', () {
    const header = 'a_session_project=secret; Path=/; HttpOnly; SameSite=None';
    expect(
      () => Cookie.fromSetCookieValue(header),
      throwsA(isA<HttpException>()),
    );
    final cookie = parseSessionCookies(
      header,
      Uri.parse('https://api.nozdog.xyz/v1'),
    ).single;
    expect(cookie.name, 'a_session_project');
    expect(cookie.value, 'secret');
    expect(cookie.secure, isTrue);
    expect(cookie.httpOnly, isTrue);
    expect(cookie.sameSite, SameSite.none);
    expect(
      () => parseSessionCookies(header, Uri.parse('http://localhost/v1')),
      throwsA(isA<HttpException>()),
    );
  });

  test('combined cookies preserve expiry and existing Secure attributes', () {
    final cookies = parseSessionCookies(
      'first=one; Expires=Wed, 09 Jun 2027 10:18:14 GMT; SameSite=None,second=two; Secure; HttpOnly',
      Uri.parse('https://api.nozdog.xyz/v1'),
    );
    expect(cookies.map((cookie) => cookie.name), ['first', 'second']);
    expect(cookies.every((cookie) => cookie.secure), isTrue);
    expect(cookies.first.expires, DateTime.utc(2027, 6, 9, 10, 18, 14));
  });

  test(
    'session cookie is sent immediately and survives a new client',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final directory = await Directory.systemTemp.createTemp('kud-session-');
      final originalPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _Paths(directory.path);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        await server.close(force: true);
        PathProviderPlatform.instance = originalPaths;
        await directory.delete(recursive: true);
      });
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/v1/account/sessions/email') {
          request.response.cookies.add(
            Cookie('a_session_project', 'test-secret')
              ..httpOnly = true
              ..path = '/'
              ..maxAge = 3600,
          );
          request.response.write('{"current":true}');
        } else {
          final authenticated = request.cookies.any(
            (cookie) =>
                cookie.name == 'a_session_project' &&
                cookie.value == 'test-secret',
          );
          request.response.statusCode = authenticated ? 200 : 401;
          request.response.write(
            jsonEncode(
              authenticated
                  ? {'authenticated': true}
                  : {
                      'message': 'Missing session',
                      'code': 401,
                      'type': 'general_unauthorized_scope',
                    },
            ),
          );
        }
        await request.response.close();
      });
      final endpoint = 'http://127.0.0.1:${server.port}/v1';
      final client = PersistentSessionClient()..setEndpoint(endpoint);
      await Account(client).createEmailPasswordSession(
        email: 'test@example.com',
        password: 'test-password',
      );
      final account = await Account(client).getPrefs();
      expect(account.data['authenticated'], isTrue);

      final restarted = PersistentSessionClient()..setEndpoint(endpoint);
      final restored = await Account(restarted).getPrefs();
      expect(restored.data['authenticated'], isTrue);
    }, _RealHttp()),
  );
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/core/account.dart';
import 'package:showdown/core/providers.dart';
import 'package:showdown/core/rest_client.dart';
import 'package:showdown/core/revoked_browser.dart';
import 'package:showdown/features/account/munkki_dialog.dart';

import 'test_helpers.dart';

class _Tokens extends AccountTokenStore {
  @override
  Future<String?> load() async => 'tok';
  @override
  Future<void> save(String t) async {}
  @override
  Future<void> clear() async {}
}

class _Browser implements RevokedBrowser {
  final opened = <String>[];
  @override
  void go(String url) => opened.add(url);
  @override
  String? take() => null;

  @override
  void leave(String url, {required String wait}) {}

  @override
  String? takeWait() => null;
}

/// The server's side of it, moved along by the tests.
class _Api {
  bool offered = true;
  bool connected = false;
  String trouble = '';
  int waiting = 0;
  bool approved = false;
  bool reachable = true;
  bool expired = false;
  final calls = <String>[];
  final browser = _Browser();

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status);

  late final client = MockClient((req) async {
    final call = '${req.method} ${req.url.path}';
    calls.add(call);
    switch (call) {
      case 'GET /api/config':
        return _json({'accounts': true, 'munkki': offered});
      case 'GET /api/accounts/me':
        return _json({
          'account': {'id': 'a1', 'handle': 'robin', 'display_name': 'Robin'},
        });
      case 'GET /api/accounts/me/munkki':
        return _json({
          'connected': connected,
          'trouble': trouble,
          'waiting': waiting,
        });
      case 'POST /api/accounts/me/munkki/connect':
        return _json({'app_link': 'munkki://showdown?connect=abc&name=Test'});
      case 'POST /api/accounts/me/munkki/wait':
        if (expired) {
          return _json({
            'error': {'code': 'munkki_connect_expired', 'message': 'x'},
          }, 410);
        }
        if (approved) {
          connected = true;
          trouble = '';
        }
        return _json({'done': approved, 'reachable': reachable});
      case 'DELETE /api/accounts/me/munkki':
        connected = false;
        return http.Response('', 204);
    }
    return _json({}, 404);
  });

  List<Override> get overrides => [
    restClientProvider.overrideWithValue(
      RestClient(baseUrl: 'http://test', client: client),
    ),
    accountTokenStoreProvider.overrideWithValue(_Tokens()),
    revokedBrowserProvider.overrideWithValue(browser),
  ];
}

void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> open(
    WidgetTester tester,
    _Api api, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      wrap(const MunkkiDialog(), overrides: api.overrides, locale: locale),
    );
    await tester.pumpAndSettle();
  }

  test('an instance that does not offer it reports nothing', () async {
    final api = _Api()..offered = false;
    final c = ProviderContainer(overrides: api.overrides);
    addTearDown(c.dispose);
    expect(await c.read(munkkiProvider.future), isNull);
    expect(api.calls, isNot(contains('GET /api/accounts/me/munkki')));
  });

  testWidgets('connecting shows a code until the phone approves', (
    tester,
  ) async {
    final api = _Api();
    await open(tester, api);
    await tester.tap(key('munkki-connect'));
    await tester.pumpAndSettle();
    expect(key('munkki-qr'), findsOneWidget);

    await tester.tap(key('munkki-open-here'));
    expect(api.browser.opened, ['munkki://showdown?connect=abc&name=Test']);

    api.reachable = false;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(key('munkki-unreachable'), findsOneWidget);
    expect(key('munkki-qr'), findsOneWidget);

    api
      ..reachable = true
      ..approved = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(key('munkki-qr'), findsNothing);
    expect(key('munkki-connected'), findsOneWidget);

    // It has its answer, so it stops asking.
    final asked = api.calls.length;
    await tester.pump(const Duration(seconds: 10));
    expect(api.calls.length, asked);
  });

  testWidgets('an expired code goes away and says so', (tester) async {
    final api = _Api()..expired = true;
    await open(tester, api);
    await tester.tap(key('munkki-connect'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(key('munkki-qr'), findsNothing);
    expect(find.textContaining('expired'), findsOneWidget);
    expect(key('munkki-connect'), findsOneWidget);
  });

  testWidgets('cancelling stops the asking', (tester) async {
    final api = _Api();
    await open(tester, api);
    await tester.tap(key('munkki-connect'));
    await tester.pumpAndSettle();
    await tester.tap(key('munkki-cancel'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    expect(api.calls, isNot(contains('POST /api/accounts/me/munkki/wait')));
    expect(key('munkki-connect'), findsOneWidget);
  });

  testWidgets('disconnecting is confirmed first', (tester) async {
    final api = _Api()
      ..connected = true
      ..waiting = 2;
    await open(tester, api);
    expect(find.text('2 recaps are still on their way.'), findsOneWidget);
    await tester.tap(key('munkki-off'));
    await tester.pumpAndSettle();
    expect(api.calls, isNot(contains('DELETE /api/accounts/me/munkki')));
    await tester.tap(key('munkki-off'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('DELETE /api/accounts/me/munkki'));
    expect(key('munkki-connect'), findsOneWidget);
  });

  testWidgets('a connection ended on the phone offers a new one, in German', (
    tester,
  ) async {
    final api = _Api()..trouble = 'gone';
    await open(tester, api, locale: const Locale('de'));
    expect(key('munkki-gone'), findsOneWidget);
    expect(find.text('Munkki verbinden'), findsOneWidget);
  });
}

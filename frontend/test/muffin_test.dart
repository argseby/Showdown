import 'dart:convert';

import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/core/account.dart';
import 'package:showdown/core/providers.dart';
import 'package:showdown/core/rest_client.dart';
import 'package:showdown/core/revoked_browser.dart';
import 'package:showdown/features/account/muffin_dialog.dart';

import 'test_helpers.dart';

class _Tokens extends AccountTokenStore {
  _Tokens(this.token);
  final String? token;
  @override
  Future<String?> load() async => token;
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

class _Api {
  bool offered = true;
  bool signedIn = true;
  bool connected = false;
  bool down = false;

  /// Whether Muffin recognises the player by the shared ID.
  bool known = false;
  final calls = <String>[];
  final browser = _Browser();

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status);

  late final client = MockClient((req) async {
    final call = '${req.method} ${req.url.path}';
    calls.add(call);
    if (down && req.url.path.contains('muffin')) {
      return _json({
        'error': {'code': 'muffin_unreachable', 'message': 'x'},
      }, 502);
    }
    switch (call) {
      case 'GET /api/config':
        return _json({'accounts': true, 'muffin': offered});
      case 'GET /api/accounts/me':
        return _json({
          'account': {'id': 'a1', 'handle': 'robin', 'display_name': 'Robin'},
        });
      case 'GET /api/accounts/me/muffin':
        return _json({'connected': connected});
      case 'POST /api/accounts/me/muffin/code':
        if (known) {
          connected = true;
          return _json({'connected': true});
        }
        return _json({'code': 'MK47TQ', 'link': 'https://muffin.example/x'});
      case 'DELETE /api/accounts/me/muffin':
        connected = false;
        return http.Response('', 204);
    }
    return _json({}, 404);
  });

  List<Override> get overrides => [
    restClientProvider.overrideWithValue(
      RestClient(baseUrl: 'http://test', client: client),
    ),
    accountTokenStoreProvider.overrideWithValue(
      _Tokens(signedIn ? 'tok' : null),
    ),
    revokedBrowserProvider.overrideWithValue(browser),
  ];
}

void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> open(WidgetTester tester, _Api api) async {
    await tester.pumpWidget(wrap(const MuffinPage(), overrides: api.overrides));
    await tester.pumpAndSettle();
  }

  testWidgets('connecting opens Muffin and shows the code', (tester) async {
    final api = _Api();
    await open(tester, api);
    expect(api.calls, isNot(contains('POST /api/accounts/me/muffin/code')));
    await tester.tap(key('muffin-connect'));
    await tester.pumpAndSettle();
    expect(api.browser.opened, ['https://muffin.example/x']);
    expect(find.text('MK47TQ'), findsOneWidget);
  });

  testWidgets('someone Muffin recognises needs no code', (tester) async {
    final api = _Api()..known = true;
    await open(tester, api);
    await tester.tap(key('muffin-connect'));
    await tester.pumpAndSettle();
    expect(api.browser.opened, isEmpty);
    expect(key('muffin-connected'), findsOneWidget);
  });

  testWidgets('disconnecting is confirmed first', (tester) async {
    final api = _Api()..connected = true;
    await open(tester, api);
    await tester.tap(key('muffin-off'));
    await tester.pumpAndSettle();
    expect(api.connected, isTrue);
    await tester.tap(key('muffin-off'));
    await tester.pumpAndSettle();
    expect(api.connected, isFalse);
    expect(key('muffin-connect'), findsOneWidget);
  });

  testWidgets('says so when Muffin does not answer', (tester) async {
    final api = _Api()..down = true;
    await open(tester, api);
    expect(key('muffin-down'), findsOneWidget);
    api.down = false;
    await tester.tap(key('muffin-retry'));
    await tester.pumpAndSettle();
    expect(key('muffin-connect'), findsOneWidget);
  });

  testWidgets('asks a guest to sign in', (tester) async {
    await open(tester, _Api()..signedIn = false);
    expect(key('muffin-sign-in'), findsOneWidget);
    expect(key('muffin-connect'), findsNothing);
  });

  testWidgets('an instance without it says so', (tester) async {
    final api = _Api()..offered = false;
    await open(tester, api);
    expect(key('muffin-off-here'), findsOneWidget);
    expect(api.calls, isNot(contains('GET /api/accounts/me/muffin')));
  });
}

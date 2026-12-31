import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showdown/core/account.dart';
import 'package:showdown/core/providers.dart';
import 'package:showdown/core/rest_client.dart';
import 'package:showdown/core/revoked_browser.dart';
import 'package:showdown/features/account/account_dialog.dart';

import 'test_helpers.dart';

const _appLink =
    'revoked://signin?client_id=https%3A%2F%2Fpoker.example&revoked_return=background';

/// What `revoked_sign_in` writes, in English: the button and the panel are
/// the package's, so these are the words a player reads.
const _scan = 'Scan this code with the Revoked app on your phone.';
const _declined = 'Sign-in declined.';
const _failed = 'Signing in didn’t work. Please try again.';

class _MemoryTokens extends AccountTokenStore {
  String? token;

  @override
  Future<String?> load() async => token;

  @override
  Future<void> save(String t) async => token = t;

  @override
  Future<void> clear() async => token = null;
}

class _FakeBrowser implements RevokedBrowser {
  _FakeBrowser([this._error]);

  String? _error;
  final opened = <String>[];

  @override
  void go(String url) => opened.add(url);

  @override
  String? take() {
    final error = _error;
    _error = null;
    return error;
  }

  String? left;
  String? wait;

  @override
  void leave(String url, {required String wait}) {
    left = url;
    this.wait = wait;
  }

  @override
  String? takeWait() {
    final kept = wait;
    wait = null;
    return kept;
  }
}

/// A server whose sign-in stays unanswered until [answer] is set.
class _Server {
  _Server({this.linked = false, this.only = false});

  final bool linked;
  final bool only;
  Map<String, dynamic>? answer;
  int asked = 0;
  final seen = <String>[];
  final started = <String>[];

  late final rest = RestClient(
    baseUrl: 'http://test',
    client: MockClient((req) async {
      seen.add(req.url.path);
      switch (req.url.path) {
        case '/api/config':
          return http.Response(
            '{"ice_servers":[],"accounts":true,"revoked_sign_in":true,'
            '"revoked_default_server":"https://api.revoked.link",'
            '"revoked_only":$only,"version":"v1.2.3"}',
            200,
          );
        case '/api/accounts/revoked/start':
          // The button posts a body of its own, so the server the player
          // picked rides in the address instead.
          final body = jsonDecode(req.body) as Map;
          final issuer =
              (body['issuer'] as String?) ??
              req.url.queryParameters['issuer'] ??
              '';
          started.add(issuer);
          return http.Response(
            jsonEncode({
              'app_link': _appLink,
              'web_link': 'https://api.revoked.link/oidc/authorize?x=1',
              'wait': 'page-key',
              // The server's normalized form of what was typed.
              'issuer': issuer.startsWith('http') ? issuer : 'https://$issuer',
              'check_code': '0D2-99B',
            }),
            200,
          );
        case '/api/accounts/revoked/wait':
          asked++;
          expect(jsonDecode(req.body), containsPair('wait', 'page-key'));
          return http.Response(jsonEncode(answer ?? {'done': false}), 200);
        case '/api/accounts/revoked/finish':
          if (linked) {
            return http.Response(
              '{"token":"t","account":{"id":"a","handle":"robin",'
              '"display_name":"Robin","created_at":0}}',
              200,
            );
          }
          return http.Response(
            '{"pending":true,"claim":"claim-1",'
            '"issuer":"https://revoked.example","suggested_handle":"robin",'
            '"name":"Robin"}',
            200,
          );
      }
      return http.Response('{}', 404);
    }),
  );
}

Future<_FakeBrowser> _openPanel(
  WidgetTester tester,
  _Server server, {
  Size size = const Size(1280, 800),
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  final browser = await _openAccount(
    tester,
    server,
    size: size,
    platform: platform,
  );
  await tester.ensureVisible(find.byKey(const Key('revoked-continue')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('revoked-continue')));
  await tester.pumpAndSettle();
  return browser;
}

Future<_FakeBrowser> _openAccount(
  WidgetTester tester,
  _Server server, {
  Size size = const Size(1280, 800),
  // A computer unless a test says otherwise: that is where a web page
  // cannot know whether the app is here, so the code leads.
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  SharedPreferences.setMockInitialValues({});
  debugDefaultTargetPlatformOverride = platform;
  // A safety net only: the binding checks the foundation debug variables
  // when the test body returns, which is before any tear-down runs, so
  // the tests below go through [signInTest], which puts it back in time.
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The panel's footer marks the wait with a mark that fades its bars in
  // turn, which never settles. The package stands it still when the
  // platform asks for less motion, and so does this.
  tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(
    tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
  );
  final browser = _FakeBrowser();
  await tester.pumpWidget(
    wrap(
      Builder(
        builder: (context) => PrimaryButton(
          key: const Key('open-account'),
          onPressed: () => showAccountDialog(context),
          child: const Text('Open'),
        ),
      ),
      overrides: [
        restClientProvider.overrideWithValue(server.rest),
        revokedBrowserProvider.overrideWithValue(browser),
        accountTokenStoreProvider.overrideWithValue(_MemoryTokens()),
      ],
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-account')));
  await tester.pumpAndSettle();
  return browser;
}

Future<void> _nextAsk(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

/// `testWidgets` for a test that opens the account panel: it puts the
/// platform override back before the body returns. The test binding reads
/// the foundation debug variables the moment the body is done — a
/// tear-down would be too late, and every test in the file would fail with
/// "the value of a foundation debug variable was changed by the test".
void signInTest(String description, Future<void> Function(WidgetTester) body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

void main() {
  signInTest('the button shows a code to scan, and does not leave the page', (
    tester,
  ) async {
    final server = _Server();
    final browser = await _openPanel(tester, server);

    expect(find.text(_scan), findsOneWidget);
    expect(find.textContaining('0D2-99B'), findsOneWidget);
    expect(
      browser.opened,
      isEmpty,
      reason: 'with no app here a revoked:// link does nothing at all',
    );

    await tester.tap(find.byKey(const Key('revoked-open')));
    expect(browser.opened, [_appLink]);

    await tester.tap(find.byKey(const Key('revoked-close')));
    await tester.pumpAndSettle();
  });

  signInTest('it keeps asking until the answer comes, then asks for a handle', (
    tester,
  ) async {
    final server = _Server();
    await _openPanel(tester, server);

    await _nextAsk(tester);
    await _nextAsk(tester);
    expect(server.asked, 2);
    expect(find.text(_scan), findsOneWidget);

    server.answer = {'done': true, 'code': 'one-time', 'error': ''};
    await _nextAsk(tester);

    expect(find.text(_scan), findsNothing);
    expect(find.text('Pick your name'), findsOneWidget);
  });

  signInTest('a known identity is simply signed in', (tester) async {
    final server = _Server(linked: true);
    await _openPanel(tester, server);

    server.answer = {'done': true, 'code': 'one-time', 'error': ''};
    await _nextAsk(tester);

    expect(server.seen, contains('/api/accounts/revoked/finish'));
    expect(find.text(_scan), findsNothing);
    // The account dialog has done its job too.
    expect(find.byKey(const Key('revoked-continue')), findsNothing);
  });

  signInTest('the sign-in starts with the default server, and says so', (
    tester,
  ) async {
    final server = _Server();
    await _openPanel(tester, server);

    expect(server.started, ['https://api.revoked.link']);
    await tester.tap(find.byKey(const Key('revoked-close')));
    await tester.pumpAndSettle();
    expect(find.text('api.revoked.link'), findsOneWidget);
  });

  signInTest('a player changes the server, and it is remembered', (
    tester,
  ) async {
    final server = _Server();
    await _openAccount(tester, server);

    await tester.tap(find.byKey(const Key('revoked-server-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('revoked-server')),
      'own.example',
    );
    // Kept once this server has shown it can reach the address.
    await tester.tap(find.byKey(const Key('revoked-server-use')));
    await tester.pumpAndSettle();
    expect(server.started, ['own.example']);
    expect(find.text('own.example'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pref:revoked_server'), 'https://own.example');

    // The next sign-in goes there, and the default stays one tap away.
    await tester.tap(find.byKey(const Key('revoked-continue')));
    await tester.pumpAndSettle();
    expect(server.started.last, 'https://own.example');
    await tester.tap(find.byKey(const Key('revoked-close')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('revoked-server-edit')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('revoked-server-default')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('revoked-server-default')));
    await tester.pumpAndSettle();
    expect(find.text('api.revoked.link'), findsOneWidget);
  });

  signInTest('an answer that is not a yes ends the sign-in', (tester) async {
    final server = _Server();
    await _openPanel(tester, server);

    server.answer = {'done': true, 'code': '', 'error': 'issuer_mismatch'};
    await _nextAsk(tester);

    expect(find.text(_failed), findsOneWidget);
    expect(server.seen, isNot(contains('/api/accounts/revoked/finish')));
  });

  signInTest('a decline on the phone reaches the page', (tester) async {
    final server = _Server();
    await _openPanel(tester, server);

    server.answer = {'done': true, 'code': '', 'error': 'access_denied'};
    await _nextAsk(tester);

    expect(find.text(_scan), findsNothing);
    expect(find.text(_declined), findsOneWidget);
    expect(server.seen, isNot(contains('/api/accounts/revoked/finish')));
  });

  signInTest('closing the panel stops asking', (tester) async {
    final server = _Server();
    await _openPanel(tester, server);

    await tester.tap(find.byKey(const Key('revoked-close')));
    await tester.pumpAndSettle();
    final asked = server.asked;
    await _nextAsk(tester);

    expect(server.asked, asked);
    expect(find.text(_declined), findsNothing);
    expect(find.text(_failed), findsNothing);
  });

  signInTest('a phone app opens Revoked at once', (tester) async {
    final server = _Server();
    final browser = await _openPanel(
      tester,
      server,
      size: const Size(375, 812),
      platform: TargetPlatform.android,
    );

    expect(browser.opened, [_appLink]);
    // And the panel waits behind it, with the code for another device.
    expect(
      find.text('On another device? Scan this code there.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('revoked-close')));
    await tester.pumpAndSettle();
  });

  for (final size in const [
    Size(320, 640),
    Size(375, 812),
    Size(812, 375),
    Size(768, 1024),
    Size(1280, 800),
  ]) {
    signInTest('the panel fits at ${size.width}x${size.height}', (
      tester,
    ) async {
      final server = _Server();
      await _openPanel(tester, server, size: size);

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('revoked-open')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('revoked-close')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('revoked-close')).hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('revoked-close')));
      await tester.pumpAndSettle();
    });
  }

  signInTest('a failure that came back through the address is explained', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    await tester.pumpWidget(
      app(
        overrides: [
          restClientProvider.overrideWithValue(server.rest),
          revokedBrowserProvider.overrideWithValue(
            _FakeBrowser('access_denied'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The sign-in was declined.'), findsOneWidget);

    // Let the toast time itself out; otherwise its timer outlives the test.
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
  });

  signInTest('an ordinary visit does not touch the sign-in', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    await tester.pumpWidget(
      app(
        overrides: [
          restClientProvider.overrideWithValue(server.rest),
          revokedBrowserProvider.overrideWithValue(_FakeBrowser()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(server.seen.where((s) => s.contains('/revoked/')), isEmpty);
  });

  signInTest('where revoked is the only way in, it is all that is shown', (
    tester,
  ) async {
    final server = _Server(only: true);
    final browser = await _openAccount(tester, server);

    expect(find.byKey(const Key('account-password')), findsNothing);
    expect(find.byKey(const Key('revoked-server-edit')), findsNothing);

    await tester.tap(find.byKey(const Key('revoked-in-browser')));
    await tester.pumpAndSettle();
    expect(browser.left, startsWith('https://api.revoked.link/'));
    expect(browser.wait, 'page-key');

    // A profile from before still has its password, but no new one is made.
    await tester.tap(find.byKey(const Key('account-by-password')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-password')), findsOneWidget);
    expect(find.byKey(const Key('account-switch-mode')), findsNothing);
  });

  for (final linked in [true, false]) {
    signInTest('back from the page, the sign-in is finished ($linked)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final server = _Server(linked: linked)
        ..answer = {'done': true, 'code': 'one-time', 'error': ''};
      final tokens = _MemoryTokens();
      await tester.pumpWidget(
        app(
          overrides: [
            restClientProvider.overrideWithValue(server.rest),
            revokedBrowserProvider.overrideWithValue(
              _FakeBrowser()..wait = 'page-key',
            ),
            accountTokenStoreProvider.overrideWithValue(tokens),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(tokens.token, linked ? 't' : isNull);
      expect(
        find.text('Pick your name'),
        linked ? findsNothing : findsOneWidget,
      );
    });
  }
}

import 'package:web/web.dart' as web;

import 'revoked_browser.dart';

String? _captured;
bool _looked = false;

/// Reads the reason and takes it back out of the address. Called from `main`
/// before the router exists: the router remembers the location it was built
/// with and puts the query back when it next writes history.
void captureRevokedReturn() {
  if (_looked) return;
  _looked = true;
  // Back from the server's page: go on where the player left.
  final path = web.window.sessionStorage.getItem('revoked_path');
  if (path != null && path.startsWith('/') && Uri.base.path == '/') {
    web.window.history.replaceState(
      null,
      '',
      '$path${Uri.base.hasQuery ? '?${Uri.base.query}' : ''}',
    );
  }
  final q = Uri.base.queryParameters;
  final error = q['revoked_error'];
  if (error == null) return;
  _captured = error;
  final rest = Map<String, String>.from(q)..remove('revoked_error');
  final cleaned = Uri.base.replace(queryParameters: rest.isEmpty ? null : rest);
  web.window.history.replaceState(
    null,
    '',
    rest.isEmpty ? cleaned.path : cleaned.toString(),
  );
}

class _WebRevokedBrowser implements RevokedBrowser {
  @override
  void go(String url) => web.window.location.assign(url);

  @override
  String? take() {
    // Whatever remounts the scope, the reason is handed over once.
    captureRevokedReturn();
    final error = _captured;
    _captured = null;
    return error;
  }

  static const _waitKey = 'revoked_wait';
  static const _pathKey = 'revoked_path';

  @override
  void leave(String url, {required String wait}) {
    web.window.sessionStorage
      ..setItem(_waitKey, wait)
      ..setItem(_pathKey, web.window.location.pathname);
    web.window.location.assign(url);
  }

  @override
  String? takeWait() {
    final wait = web.window.sessionStorage.getItem(_waitKey);
    web.window.sessionStorage
      ..removeItem(_waitKey)
      ..removeItem(_pathKey);
    return wait;
  }
}

RevokedBrowser createRevokedBrowser() => _WebRevokedBrowser();

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'link_opener.dart';
import 'rest_client.dart';
import 'revoked_browser.dart';

final restClientProvider = Provider<RestClient>((ref) => RestClient());

/// The build the API reports, for the start screen's footer. Null while it
/// loads, and after a failure.
final serverVersionProvider = FutureProvider<String?>(
  (ref) => ref.read(restClientProvider).serverVersion(),
);

/// Whether this instance offers player profiles. False everywhere by
/// default, and then nothing about sign-in is shown.
final accountsEnabledProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).accountsEnabled(),
);

/// Whether this instance offers "sign in with revoked". Shown only next
/// to the password fields, and only when the server says so.
final revokedSignInEnabledProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).revokedSignInEnabled(),
);

/// Whether signing in with revoked is the only way to a new profile. The
/// password is then left to profiles that already have one.
final revokedOnlyProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).revokedOnly(),
);

/// Whether this instance offers to keep the table a player is at in their
/// own revoked vault. Only a profile that signs in with revoked has one.
final revokedNowPlayingProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).revokedNowPlayingEnabled(),
);

/// Whether this instance offers to send a player's poker nights to Munkki.
final munkkiEnabledProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).munkkiEnabled(),
);

/// Whether this instance lets a player see their profile in Muffin.
final muffinEnabledProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).muffinEnabled(),
);

/// The revoked server the sign-in starts with, until the player changes it.
final revokedDefaultServerProvider = FutureProvider<String>(
  (ref) => ref.read(restClientProvider).revokedDefaultServer(),
);

/// The browser half of the revoked sign-in: opening the app on this device.
final revokedBrowserProvider = Provider<RevokedBrowser>(
  (ref) => RevokedBrowser.create(),
);

/// Whether this instance lets a player be told what to do on their turn
/// (`PLAYER_ADVICE`). It governs the recommendation alone: what a player's
/// own cards make is read back to them on every instance.
final playerAdviceEnabledProvider = FutureProvider<bool>(
  (ref) => ref.read(restClientProvider).playerAdviceEnabled(),
);

/// Opens external links (the project page in the footer) in a new tab.
final linkOpenerProvider = Provider<LinkOpener>((ref) => LinkOpener.create());

/// The table the viewer has just joined from the join page, so the play
/// page shows the table rules once; null after that and after a reload.
class JustJoinedNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void mark(String tableId) => state = tableId;

  void clear() => state = null;
}

final justJoinedProvider = NotifierProvider<JustJoinedNotifier, String?>(
  JustJoinedNotifier.new,
);

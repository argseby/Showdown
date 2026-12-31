import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/l10n.dart';
import '../../app/router.dart';
import '../../core/account.dart';
import '../../core/providers.dart';
import '../../core/rest_client.dart';
import 'revoked_sign_in.dart';

/// Finishes a sign-in that left for the revoked server's own page, and says
/// why one failed when the answer arrived through the address.
///
/// A page that waits for the Revoked app collects the answer itself. An
/// address without the parameter and a tab that kept no key cost nothing.
class RevokedReturnScope extends ConsumerStatefulWidget {
  const RevokedReturnScope({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<RevokedReturnScope> createState() => _RevokedReturnScopeState();
}

class _RevokedReturnScopeState extends ConsumerState<RevokedReturnScope> {
  @override
  void initState() {
    super.initState();
    // take() also strips the parameter, so a reload says it only once.
    final browser = ref.read(revokedBrowserProvider);
    final error = browser.take();
    final wait = browser.takeWait();
    if (error == null && wait == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (error != null) return _say(error);
      unawaited(_finish(wait!));
    });
  }

  void _say(String error) {
    final text = revokedErrorText(context.l10n, error);
    showToast(
      context: context,
      location: ToastLocation.bottomCenter,
      builder: (context, overlay) => SurfaceCard(child: Text(text)),
    );
  }

  Future<void> _finish(String wait) async {
    final api = ref.read(accountApiProvider);
    try {
      final answer = await api.revokedWait(wait);
      // The player came back without deciding: nothing to say.
      if (answer == null || !mounted) return;
      if (answer.code.isEmpty) return _say(answer.error);
      final res = await api.revokedFinish(answer.code);
      if (!mounted) return;
      switch (res) {
        case RevokedSignedIn():
          await ref.read(accountProvider.notifier).adoptRevoked(res);
        case RevokedNeedsHandle():
          // This scope sits above the pages, and a dialog needs one.
          final page = ref
              .read(routerProvider)
              .routerDelegate
              .navigatorKey
              .currentContext;
          if (page != null && page.mounted) {
            await showRevokedHandleDialog(page, res);
          }
      }
    } on ApiException catch (e) {
      if (mounted) {
        _say(e.code == 'revoked_sign_in_expired' ? 'expired' : 'failed');
      }
    } catch (e, stack) {
      debugPrint('revoked sign-in could not finish: $e\n$stack');
      if (mounted) _say('failed');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

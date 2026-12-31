import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/account.dart';
import '../../core/providers.dart';
import '../../core/rest_client.dart';
import 'revoked_sign_in.dart';
import 'visibility_dialog.dart';

/// Sign in, or make a profile. Profiles are optional everywhere: this
/// dialog is only ever reached by a player who went looking for it.
Future<void> showAccountDialog(BuildContext context, {bool register = false}) =>
    showOverlay<void>(
      context,
      const DialogConfiguration(),
      builder: (context) => AccountDialog(register: register),
    ).future;

class AccountDialog extends ConsumerStatefulWidget {
  const AccountDialog({super.key, this.register = false});

  /// Opens on the sign-up side; the dialog switches either way.
  final bool register;

  @override
  ConsumerState<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends ConsumerState<AccountDialog> {
  late bool _register = widget.register;
  final _handle = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Where revoked is the only way in, the password waits behind a link for
  /// the profiles that still have one.
  bool _byPassword = false;

  /// Shown once after sign-up: the only way back in without the password.
  String? _recoveryCode;

  /// After the code is written down: who may see which part of the new
  /// profile. Asked here so the choice is made before there is anything
  /// to see, rather than found in a menu later.
  bool _choosing = false;
  final Map<String, String> _visibility = {
    for (final section in visibilitySections) section: 'friends',
  };

  Future<void> _finish() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(accountProvider.notifier).setVisibilityAll(_visibility);
      if (mounted) unawaited(closeOverlay<void>(context));
    } on ApiException catch (e) {
      // The profile exists either way; only the choices failed to save.
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _handle.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final handle = _handle.text.trim();
    final password = _password.text;
    if (handle.isEmpty || password.isEmpty) {
      setState(() => _error = l10n.accountMissingFields);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notifier = ref.read(accountProvider.notifier);
      if (_register) {
        final code = await notifier.register(
          handle: handle,
          password: password,
        );
        if (mounted) setState(() => _recoveryCode = code);
      } else {
        await notifier.signIn(handle: handle, password: password);
        if (mounted) unawaited(closeOverlay<void>(context));
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'handle_taken' => l10n.accountHandleTaken,
            'bad_credentials' => l10n.accountBadCredentials,
            'accounts_disabled' => l10n.accountsOff,
            _ => e.message,
          },
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = context.l10n.errGeneric('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (_choosing) {
      return AlertDialog(
        title: Text(l10n.visTitle),
        content: SizedBox(
          width: 400,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.visSignUpBody).muted().small(),
                  const Gap(12),
                  VisibilitySections(
                    key: const Key('account-visibility-sections'),
                    value: _visibility,
                    enabled: !_busy,
                    onPick: (section, value) =>
                        setState(() => _visibility[section] = value),
                  ),
                  if (_error != null) ...[
                    const Gap(8),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.destructive),
                    ).small(),
                  ],
                  const Gap(8),
                  Text(l10n.visChangeLater).muted().xSmall(),
                ],
              ),
            ),
          ),
        ),
        actions: [
          PrimaryButton(
            key: const Key('account-visibility-done'),
            enabled: !_busy,
            onPressed: _finish,
            child: Text(l10n.visFinish),
          ),
        ],
      );
    }
    final code = _recoveryCode;
    if (code != null) {
      // Sign-up is done; this code is shown once and never again.
      return AlertDialog(
        title: Text(l10n.accountRecoveryTitle),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.accountRecoveryBody).muted().small(),
              const Gap(12),
              Container(
                key: const Key('account-recovery-code'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.muted,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.border),
                ),
                child: SelectableText(
                  code,
                  style: const TextStyle(fontFamily: monoFont, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
              ),
              const Gap(8),
              OutlineButton(
                onPressed: () =>
                    unawaited(Clipboard.setData(ClipboardData(text: code))),
                leading: const Icon(LucideIcons.copy, size: 14),
                child: Text(l10n.accountRecoveryCopy),
              ),
            ],
          ),
        ),
        actions: [
          PrimaryButton(
            key: const Key('account-recovery-done'),
            onPressed: () => setState(() => _choosing = true),
            child: Text(l10n.accountRecoveryDone),
          ),
        ],
      );
    }
    final config = ref.watch(revokedOnlyProvider);
    if (config.isLoading) {
      // Which form it will be is not known yet; neither is shown on a guess.
      return AlertDialog(
        title: Text(l10n.accountSignInTitle),
        content: const SizedBox(
          width: 360,
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (config.value == true && !_byPassword) {
      return AlertDialog(
        title: Text(l10n.accountSignInTitle),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.revokedOnlyBody).muted().small(),
                const Gap(16),
                const RevokedSignInSection(),
                GhostButton(
                  key: const Key('account-by-password'),
                  onPressed: () => setState(() {
                    _byPassword = true;
                    _register = false;
                  }),
                  child: Text(l10n.accountByPassword).small(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay<void>(context),
            child: Text(l10n.cancel),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(
        _register ? l10n.accountCreateTitle : l10n.accountSignInTitle,
      ),
      content: SizedBox(
        width: 360,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _register ? l10n.accountCreateBody : l10n.accountSignInBody,
                ).muted().small(),
                const Gap(12),
                TextField(
                  key: const Key('account-handle'),
                  controller: _handle,
                  placeholder: Text(l10n.accountHandle),
                  autofocus: true,
                  onSubmitted: (_) => _submit(),
                ),
                const Gap(8),
                TextField(
                  key: const Key('account-password'),
                  controller: _password,
                  placeholder: Text(l10n.accountPassword),
                  obscureText: true,
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...[
                  const Gap(8),
                  Text(
                    _error!,
                    key: const Key('account-error'),
                    style: TextStyle(
                      color: theme.colorScheme.destructive,
                      fontSize: 12,
                    ),
                  ),
                ],
                const Gap(10),
                if (_byPassword)
                  GhostButton(
                    key: const Key('account-by-revoked'),
                    onPressed: () => setState(() {
                      _byPassword = false;
                      _error = null;
                    }),
                    child: Text(l10n.accountByRevoked).small(),
                  )
                else ...[
                  GhostButton(
                    key: const Key('account-switch-mode'),
                    onPressed: () => setState(() {
                      _register = !_register;
                      _error = null;
                    }),
                    child: Text(
                      _register ? l10n.accountHaveOne : l10n.accountNeedOne,
                    ).small(),
                  ),
                  const RevokedSignInSection(),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlineButton(
          onPressed: () => closeOverlay<void>(context),
          child: Text(l10n.cancel),
        ),
        PrimaryButton(
          key: const Key('account-submit'),
          onPressed: _busy ? null : _submit,
          child: Text(_register ? l10n.accountCreate : l10n.accountSignIn),
        ),
      ],
    );
  }
}

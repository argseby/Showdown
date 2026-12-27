import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/l10n.dart';
import '../../core/account.dart';
import '../../core/providers.dart';
import '../../core/rest_client.dart';

/// "Poker nights in Munkki": this instance sends the player's Munkki account
/// a recap of every evening. The code carries the key it is encrypted with,
/// and what becomes of it is decided on their phone.
Future<void> showMunkkiDialog(BuildContext context) => showOverlay<void>(
  context,
  const DialogConfiguration(),
  builder: (context) => const MunkkiDialog(),
).future;

class MunkkiDialog extends ConsumerStatefulWidget {
  const MunkkiDialog({super.key});

  @override
  ConsumerState<MunkkiDialog> createState() => _MunkkiDialogState();
}

class _MunkkiDialogState extends ConsumerState<MunkkiDialog> {
  static const _askEvery = Duration(seconds: 2);
  static const _qrSize = 220.0;

  Timer? _timer;
  bool _asking = false;
  bool _busy = false;
  bool _confirmingOff = false;
  bool _unreachable = false;
  String? _error;

  /// The connection on the screen, waiting for the phone.
  String? _appLink;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _connect() async {
    final token = ref.read(accountProvider.notifier).token;
    if (token == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await ref.read(accountApiProvider).munkkiConnect(token);
      if (!mounted) return;
      setState(() {
        _appLink = link;
        _unreachable = false;
      });
      _timer = Timer.periodic(_askEvery, (_) => _ask(token));
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.munkkiFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ask(String token) async {
    if (_asking) return;
    _asking = true;
    try {
      final answer = await ref.read(accountApiProvider).munkkiWait(token);
      if (!mounted) return;
      if (answer.done) {
        ref.invalidate(munkkiProvider);
        await ref.read(munkkiProvider.future);
        if (mounted) _stopWaiting();
      } else {
        setState(() => _unreachable = !answer.reachable);
      }
    } on ApiException catch (e) {
      if (mounted && e.code == 'munkki_connect_expired') {
        _stopWaiting(error: context.l10n.munkkiExpired);
      }
      // Anything else is a bad moment, not an answer: ask again.
    } catch (_) {
      // Likewise: a phone browser loses its connection when it is put away.
    } finally {
      _asking = false;
    }
  }

  void _stopWaiting({String? error}) {
    _timer?.cancel();
    setState(() {
      _appLink = null;
      _error = error;
    });
  }

  Future<void> _turnOff() async {
    final token = ref.read(accountProvider.notifier).token;
    if (token == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(accountApiProvider).munkkiOff(token);
      ref.invalidate(munkkiProvider);
      await ref.read(munkkiProvider.future);
      if (mounted) setState(() => _confirmingOff = false);
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.munkkiFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The code for a phone, and the link for this device. A phone most likely
  /// has Munkki itself, so there the link leads.
  List<Widget> _approval(AppLocalizations l10n, String link) {
    final onPhone =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    void open() => ref.read(revokedBrowserProvider).go(link);
    const openKey = Key('munkki-open-here');
    final openHere = onPhone
        ? PrimaryButton(
            key: openKey,
            onPressed: open,
            child: Text(l10n.munkkiOpenHere),
          )
        : OutlineButton(
            key: openKey,
            onPressed: open,
            child: Text(l10n.munkkiOpenHere),
          );
    return [
      if (onPhone) ...[openHere, const Gap(16)],
      Text(onPhone ? l10n.munkkiScanElsewhere : l10n.munkkiScan).small(),
      const Gap(10),
      Center(
        child: Container(
          key: const Key('munkki-qr'),
          color: const Color(0xFFFFFFFF),
          padding: const EdgeInsets.all(8),
          child: QrImageView(data: link, size: _qrSize),
        ),
      ),
      if (!onPhone) ...[const Gap(12), openHere],
      if (_unreachable) ...[
        const Gap(10),
        Text(
          l10n.munkkiUnreachable,
          key: const Key('munkki-unreachable'),
        ).muted().small(),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(munkkiProvider).value ?? munkkiNone;
    final link = _appLink;

    final List<Widget> body;
    if (link != null) {
      body = _approval(l10n, link);
    } else {
      body = [
        Text(l10n.munkkiBody).small(),
        const Gap(8),
        Text(l10n.munkkiPrivacy).muted().small(),
        const Gap(14),
        if (state.connected) ...[
          Row(
            key: const Key('munkki-connected'),
            children: [
              const Icon(LucideIcons.check, size: 14),
              const Gap(6),
              Expanded(child: Text(l10n.munkkiConnected).small()),
            ],
          ),
          if (state.waiting > 0) ...[
            const Gap(6),
            Text(
              l10n.munkkiWaiting(state.waiting),
              key: const Key('munkki-waiting'),
            ).muted().small(),
          ],
          if (_confirmingOff) ...[
            const Gap(10),
            Text(l10n.munkkiOffBody).muted().small(),
          ],
        ] else ...[
          if (state.trouble.isNotEmpty) ...[
            Text(l10n.munkkiGone, key: const Key('munkki-gone')).small(),
            const Gap(10),
          ],
          PrimaryButton(
            key: const Key('munkki-connect'),
            onPressed: _busy ? null : _connect,
            leading: const Icon(LucideIcons.smartphone, size: 14),
            child: Text(l10n.munkkiConnect),
          ),
        ],
      ];
    }

    return AlertDialog(
      title: Text(l10n.munkkiTitle),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 360,
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...body,
              if (_error != null) ...[
                const Gap(8),
                Text(
                  _error!,
                  key: const Key('munkki-error'),
                  style: TextStyle(
                    color: theme.colorScheme.destructive,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (link != null)
          OutlineButton(
            key: const Key('munkki-cancel'),
            onPressed: _stopWaiting,
            child: Text(l10n.cancel),
          )
        else ...[
          if (state.connected)
            DestructiveButton(
              key: const Key('munkki-off'),
              onPressed: _busy
                  ? null
                  : () => _confirmingOff
                        ? _turnOff()
                        : setState(() => _confirmingOff = true),
              child: Text(l10n.munkkiOff),
            ),
          OutlineButton(
            key: const Key('munkki-close'),
            onPressed: () => closeOverlay<void>(context),
            child: Text(l10n.close),
          ),
        ],
      ],
    );
  }
}

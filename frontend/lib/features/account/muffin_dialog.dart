import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/l10n.dart';
import '../../app/theme.dart';
import '../../core/account.dart';
import '../../core/providers.dart';
import '../../core/rest_client.dart';
import '../../shared/top_bar.dart';
import 'account_dialog.dart';

/// "Muffin": the player sees this profile there, next to the other apps of
/// kiunke.dev, and can report bugs and wishes.
Future<void> showMuffinDialog(BuildContext context) => showOverlay<void>(
  context,
  const DialogConfiguration(),
  builder: (context) => Builder(
    builder: (context) => AlertDialog(
      title: Text(context.l10n.muffinTitle),
      content: const SizedBox(width: 340, child: MuffinPanel()),
      actions: [
        OutlineButton(
          key: const Key('muffin-close'),
          onPressed: () => closeOverlay<void>(context),
          child: Text(context.l10n.close),
        ),
      ],
    ),
  ),
).future;

/// Where Muffin sends a player who wants to connect from there.
class MuffinPage extends ConsumerWidget {
  const MuffinPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final offered = ref.watch(muffinEnabledProvider);
    final account = ref.watch(accountProvider);
    final Widget body;
    if (offered.isLoading || account.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (offered.value != true) {
      body = Text(l10n.muffinOffHere, key: const Key('muffin-off-here'));
    } else if (account.value == null) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.muffinSignIn).small(),
          const Gap(14),
          PrimaryButton(
            key: const Key('muffin-sign-in'),
            onPressed: () => showAccountDialog(context),
            leading: const Icon(LucideIcons.user, size: 14),
            child: Text(l10n.accountSignIn),
          ),
        ],
      );
    } else {
      body = const MuffinPanel();
    }
    return Scaffold(
      headers: [
        TopBar(
          leading: [
            GhostButton(
              density: ButtonDensity.icon,
              onPressed: () => context.go('/'),
              child: const Icon(LucideIcons.house),
            ),
          ],
          title: Text(l10n.appTitle),
        ),
        const Divider(),
      ],
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.muffinTitle).semiBold(),
                  const Gap(8),
                  body,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The connection itself, the same in the dialog and on the page.
class MuffinPanel extends ConsumerStatefulWidget {
  const MuffinPanel({super.key});

  @override
  ConsumerState<MuffinPanel> createState() => _MuffinPanelState();
}

class _MuffinPanelState extends ConsumerState<MuffinPanel> {
  bool _busy = false;
  bool _confirmingOff = false;
  String? _error;

  /// The code on the screen, for a Muffin that is open somewhere else.
  MuffinCode? _code;

  Future<void> _run(Future<void> Function(String token) action) async {
    final token = ref.read(accountProvider.notifier).token;
    if (token == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(token);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == 'muffin_unreachable'
              ? context.l10n.muffinUnreachable
              : context.l10n.muffinFailed,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.muffinFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connect() => _run((token) async {
    final code = await ref.read(accountApiProvider).muffinCode(token);
    if (!mounted) return;
    if (code == null) return ref.invalidate(muffinProvider);
    setState(() => _code = code);
    ref.read(revokedBrowserProvider).go(code.link);
  });

  Future<void> _turnOff() => _run((token) async {
    await ref.read(accountApiProvider).muffinOff(token);
    ref.invalidate(muffinProvider);
    if (mounted) setState(() => _confirmingOff = false);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(muffinProvider);
    final code = _code;

    final List<Widget> body;
    if (state.isLoading) {
      body = [const Center(child: CircularProgressIndicator())];
    } else if (state.hasError) {
      body = [
        Text(l10n.muffinUnreachable, key: const Key('muffin-down')).small(),
        const Gap(12),
        OutlineButton(
          key: const Key('muffin-retry'),
          onPressed: () => ref.invalidate(muffinProvider),
          child: Text(l10n.muffinRetry),
        ),
      ];
    } else if (code != null) {
      body = [
        Text(l10n.muffinCodeBody).small(),
        const Gap(12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.muted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.border),
          ),
          child: SelectableText(
            code.code,
            key: const Key('muffin-code'),
            style: const TextStyle(fontFamily: monoFont, fontSize: 20),
            textAlign: TextAlign.center,
          ),
        ),
        const Gap(12),
        PrimaryButton(
          key: const Key('muffin-open'),
          onPressed: () => ref.read(revokedBrowserProvider).go(code.link),
          child: Text(l10n.muffinOpenLink),
        ),
        const Gap(6),
        OutlineButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: code.code)),
          leading: const Icon(LucideIcons.copy, size: 14),
          child: Text(l10n.muffinCopy),
        ),
      ];
    } else if (state.value ?? false) {
      body = [
        Row(
          key: const Key('muffin-connected'),
          children: [
            const Icon(LucideIcons.check, size: 14),
            const Gap(6),
            Expanded(child: Text(l10n.muffinConnected).small()),
          ],
        ),
        if (_confirmingOff) ...[
          const Gap(10),
          Text(l10n.muffinOffBody).muted().small(),
        ],
        const Gap(14),
        DestructiveButton(
          key: const Key('muffin-off'),
          onPressed: _busy
              ? null
              : () => _confirmingOff
                    ? _turnOff()
                    : setState(() => _confirmingOff = true),
          child: Text(l10n.muffinOff),
        ),
      ];
    } else {
      body = [
        Text(l10n.muffinBody).small(),
        const Gap(8),
        Text(l10n.muffinPrivacy).muted().small(),
        const Gap(14),
        PrimaryButton(
          key: const Key('muffin-connect'),
          onPressed: _busy ? null : _connect,
          child: Text(l10n.muffinConnect),
        ),
      ];
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...body,
        if (_error != null) ...[
          const Gap(8),
          Text(
            _error!,
            key: const Key('muffin-error'),
            style: TextStyle(
              color: theme.colorScheme.destructive,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

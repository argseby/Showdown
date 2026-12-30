import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/l10n.dart';
import '../../../app/preferences.dart';
import '../../../app/theme.dart';
import '../../../core/account.dart';
import '../../../core/file_saver.dart';
import '../../../core/formatting.dart';
import '../../../core/friends.dart';
import '../../../core/gamepad/gamepad.dart';
import '../../../core/gamepad/pad_section.dart';
import '../../../core/providers.dart';
import '../../../core/session_store.dart';
import '../../../core/standings.dart';
import '../../../protocol/protocol.dart';
import '../../../shared/avatars.dart';
import '../../../shared/kbd_hint.dart';
import '../../../shared/suit_painter.dart';
import '../../account/account_dialog.dart';
import '../../account/account_sheet.dart';
import '../../account/stats_dialog.dart';
import '../../admin/admin_panel.dart';
import '../../admin/table_rules_pending.dart';
import '../../admin/table_rules_section.dart';
import '../../friends/friends_dialog.dart';
import '../leaderboard_pdf.dart';
import '../log_text.dart';
import '../replay/replay_dialog.dart';
import '../table_session.dart';
import 'settings_tab.dart';
import 'standings_widgets.dart';

/// Tabs of the side panel. [admin] exists only for the table's host.
enum PanelTab { chat, log, leaderboard, settings }

/// Chat · Log · Leaderboard (· Admin for the host) with unread badges.
class SidePanel extends ConsumerStatefulWidget {
  const SidePanel({
    super.key,
    required this.tableId,
    required this.tab,
    required this.onTabChanged,
    required this.chatFocusNode,
    required this.onSendChat,
    required this.settings,
    this.adminToken,
    this.onSay,
  });

  /// Players: the quick phrases and stickers, offered in the chat too.
  final VoidCallback? onSay;

  /// Builds one page of the settings menu (voice, preferences, table).
  final Widget Function(SettingsPart part) settings;

  final String tableId;

  /// The table's admin token when this device hosts the table.
  final String? adminToken;
  final PanelTab tab;
  final ValueChanged<PanelTab> onTabChanged;
  final FocusNode chatFocusNode;
  final ValueChanged<String> onSendChat;

  @override
  ConsumerState<SidePanel> createState() => SidePanelState();
}

/// The pages inside the Settings tab. The host's pages need the admin token.
enum SettingsPage {
  voice,
  preferences,
  table,
  hostControls,
  hostRules,
  hostPlayers,
  hostChat,
  hostHands,
}

class SidePanelState extends ConsumerState<SidePanel> {
  /// The open settings page; null shows the settings menu.
  SettingsPage? _page;

  /// The panel owns its tab so that it also works inside the bottom sheet,
  /// whose overlay does not rebuild with the page. [SidePanel.tab] is the
  /// initial tab and follows keyboard toggles from the page.
  late PanelTab _tab = widget.tab;

  /// One focus node per tab: with a controller the tabs are controls (the
  /// cursor lands on the active one, ← → walk them, A selects), so a tab
  /// without any control of its own, like the leaderboard, still keeps
  /// the cursor in the panel.
  final _tabFocus = {for (final t in PanelTab.values) t: FocusNode()};

  /// The focus node of [tab]'s strip item, for the controller.
  FocusNode tabNode(PanelTab tab) => _tabFocus[tab]!;

  @override
  void dispose() {
    for (final n in _tabFocus.values) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) _tab = widget.tab;
    _markRead();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  void _select(PanelTab tab) {
    setState(() {
      _tab = tab;
      _page = null;
    });
    widget.onTabChanged(tab);
    _markRead();
  }

  /// Controller: switch tabs (LT / RT).
  void selectTab(PanelTab tab) => _select(tab);

  /// Controller B: back from a settings page; false when at the top.
  bool back() {
    if (_page != null) {
      setState(() => _page = null);
      return true;
    }
    return false;
  }

  /// The open settings page's title, for the controller legend.
  String? pageTitle(AppLocalizations l10n) =>
      _page == null ? null : _pageTitle(l10n, _page!);

  Future<void> _replay() async {
    final session = ref.read(tableSessionProvider(widget.tableId));
    final stored = ref.read(sessionProvider(widget.tableId)).value;
    final adminToken = widget.adminToken;
    final token = adminToken ?? stored?.token;
    final snapshot = session.snapshot;
    if (token == null || snapshot == null) return;
    await showReplayDialog(
      context,
      tableId: widget.tableId,
      token: token,
      admin: adminToken != null && stored == null,
      base: snapshot,
      viewerSeat: session.mySeat,
    );
  }

  void _markRead() {
    final n = ref.read(tableSessionProvider(widget.tableId).notifier);
    switch (_tab) {
      case PanelTab.chat:
        n.markChatRead();
      case PanelTab.log:
      case PanelTab.leaderboard:
      case PanelTab.settings:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = ref.watch(tableSessionProvider(widget.tableId));
    ref.listen(tableSessionProvider(widget.tableId), (_, _) => _markRead());
    final adminToken = widget.adminToken;
    final tab = _tab;
    // Phones: the text tabs do not fit in one row and the settings gear
    // ended up off-screen; icons with tooltips keep every tab in view.
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final unreadChat = tab == PanelTab.chat ? 0 : session.unreadChat;
    // Each tab is a control of its own (focus, A), for the controller.
    final tabs = Row(
      children: [
        for (final (t, icon, name) in [
          (PanelTab.chat, LucideIcons.messageCircle, l10n.tabChat),
          (PanelTab.log, LucideIcons.scrollText, l10n.tabLog),
          (PanelTab.leaderboard, LucideIcons.trophy, l10n.tabLeaderboard),
          (PanelTab.settings, LucideIcons.settings, l10n.tabSettings),
        ]) ...[
          if (t != PanelTab.chat && !narrow) const Gap(20),
          _expandIf(
            narrow,
            _PanelTabButton(
              key: ValueKey('tab-${t.name}'),
              focusNode: _tabFocus[t]!,
              active: t == tab,
              onPressed: () => _select(t),
              // The log carries no counter: only chat messages are announced.
              unread: t == PanelTab.chat ? unreadChat : 0,
              child: narrow
                  ? Tooltip(
                      tooltip: TooltipContainer(child: Text(name)).call,
                      child: Icon(icon, size: 18),
                    )
                  : Text(name),
            ),
          ),
        ],
      ],
    );
    // Inside a settings page the tab strip gives way to a back button and
    // the page title: the page is a level below the tabs.
    final page = tab == PanelTab.settings ? _page : null;
    // With a controller: is its cursor in this panel (caps show LT / RT
    // for the tabs and B for back) or elsewhere (a Back cap says how to
    // get here)? Null without a controller.
    final padHere = ref.watch(gamepadProvider) && ref.watch(padHintsProvider)
        ? ref.watch(
            padCursorProvider.select((c) => c.section == PadSection.panel),
          )
        : null;
    final header = page == null
        ? Row(
            children: [
              // Controller caps: how to get here, or how to switch tabs.
              if (padHere == false) ...[
                const KbdHint('', pad: 'Back'),
                const Gap(6),
              ],
              // With text tabs there is no room; the legend has them.
              if ((padHere ?? false) && narrow) ...[
                const KbdHint('', pad: 'LT'),
                const Gap(4),
              ],
              Expanded(
                child: narrow
                    ? tabs
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: tabs,
                      ),
              ),
              if ((padHere ?? false) && narrow) ...[
                const Gap(4),
                const KbdHint('', pad: 'RT'),
              ],
            ],
          )
        : Row(
            children: [
              GhostButton(
                key: const Key('settings-back'),
                density: ButtonDensity.icon,
                onPressed: () => setState(() => _page = null),
                child: const Icon(LucideIcons.arrowLeft),
              ),
              if (padHere ?? false) ...[
                const Gap(2),
                const KbdHint('', pad: 'B'),
              ],
              const Gap(4),
              Expanded(child: Text(_pageTitle(l10n, page)).semiBold()),
              // The rules page settles field by field; what is still typed
              // can be settled or dropped from here, where a long form
              // cannot scroll it out of reach.
              if (page == SettingsPage.hostRules)
                const TableRulesPendingActions(),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: _tabStripHeight),
          padding: EdgeInsets.symmetric(horizontal: page == null ? 16 : 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Theme.of(context).colorScheme.border),
            ),
          ),
          child: header,
        ),
        Expanded(
          child: switch (tab) {
            PanelTab.chat => ChatPanel(
              session: session,
              focusNode: widget.chatFocusNode,
              onSend: widget.onSendChat,
              onSay: widget.onSay,
            ),
            PanelTab.log => HandLog(
              session: session,
              onReplay: session.snapshot == null ? null : _replay,
            ),
            PanelTab.leaderboard => TableLeaderboard(
              tableId: widget.tableId,
              token:
                  adminToken ??
                  ref.watch(sessionProvider(widget.tableId)).value?.token,
              snapshot: session.snapshot,
            ),
            PanelTab.settings when page == null => _SettingsMenu(
              isPlayer: session.isPlayer,
              host: adminToken != null,
              onOpen: (p) => setState(() => _page = p),
            ),
            PanelTab.settings => Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: switch (page!) {
                SettingsPage.voice => widget.settings(SettingsPart.voice),
                SettingsPage.preferences => widget.settings(
                  SettingsPart.preferences,
                ),
                SettingsPage.table => widget.settings(SettingsPart.table),
                SettingsPage.hostRules => SingleChildScrollView(
                  child: TableRulesSection(
                    key: const Key('table-rules'),
                    tableId: widget.tableId,
                    token: adminToken!,
                  ),
                ),
                SettingsPage.hostControls => AdminPanel(
                  tableId: widget.tableId,
                  token: adminToken!,
                  part: AdminPart.controls,
                ),
                SettingsPage.hostPlayers => AdminPanel(
                  tableId: widget.tableId,
                  token: adminToken!,
                  part: AdminPart.players,
                ),
                SettingsPage.hostChat => AdminPanel(
                  tableId: widget.tableId,
                  token: adminToken!,
                  part: AdminPart.chat,
                ),
                SettingsPage.hostHands => AdminPanel(
                  tableId: widget.tableId,
                  token: adminToken!,
                  part: AdminPart.hands,
                ),
              },
            ),
          },
        ),
      ],
    );
  }
}

Widget _expandIf(bool expand, Widget child) =>
    expand ? Expanded(child: child) : child;

const double _tabStripHeight = 44;

/// One tab of the strip: plain text (an icon on phones), the open one in the
/// foreground colour with a line under it.
class _PanelTabButton extends StatelessWidget {
  const _PanelTabButton({
    super.key,
    required this.focusNode,
    required this.active,
    required this.onPressed,
    required this.child,
    required this.unread,
  });

  final FocusNode focusNode;
  final bool active;
  final VoidCallback onPressed;
  final Widget child;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? scheme.foreground : scheme.mutedForeground;
    return Semantics(
      selected: active,
      child: Clickable(
        focusNode: focusNode,
        onPressed: onPressed,
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        child: Container(
          height: _tabStripHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active
                    ? scheme.foreground
                    : scheme.foreground.withValues(alpha: 0),
                width: 1.5,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(color: color),
                  child: child,
                ),
              ),
              if (unread > 0) ...[
                const Gap(6),
                PrimaryBadge(child: Text('$unread')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of the panel's lists: edge to edge with a line under it.
class _PanelRow extends StatelessWidget {
  const _PanelRow({
    required this.child,
    this.highlight = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final Widget child;
  final bool highlight;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: highlight ? scheme.muted : null,
        border: Border(bottom: BorderSide(color: scheme.border)),
      ),
      child: child,
    );
  }
}

/// What stays at the bottom of a tab, under its list.
class _PanelFooter extends StatelessWidget {
  const _PanelFooter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: Theme.of(context).colorScheme.border),
      ),
    ),
    child: child,
  );
}

/// One line of the chat: a message or a system event.
class _ChatLine {
  const _ChatLine({
    required this.ts,
    required this.text,
    this.author,
    this.kind = 'system',
  });
  final int ts;
  final String text;
  final String? author;
  final String kind;
}

class ChatPanel extends StatefulWidget {
  const ChatPanel({
    super.key,
    required this.session,
    required this.focusNode,
    required this.onSend,
    this.onSay,
  });

  final TableSessionState session;
  final FocusNode focusNode;
  final ValueChanged<String> onSend;

  /// Players: opens the quick phrases and stickers next to the input.
  final VoidCallback? onSay;

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

/// The host chats under their own name, marked "(Admin)"; a seatless admin
/// view has no name and shows just the label.
String _authorLabel(AppLocalizations l10n, _ChatLine line) {
  final author = line.author ?? '';
  if (line.kind != 'admin') return author;
  if (author.isEmpty || author == 'admin') return l10n.chatAdmin;
  return '$author (${l10n.chatAdmin})';
}

class _ChatPanelState extends State<ChatPanel> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final s = widget.session;
    // Only what people wrote (and the server's own notices): table events
    // live in the log tab and are not repeated here.
    final lines = <_ChatLine>[
      for (final m in s.chat)
        _ChatLine(
          ts: m.ts,
          text: m.text,
          author: m.authorName,
          kind: m.authorKind,
        ),
    ]..sort((a, b) => a.ts.compareTo(b.ts));

    final settings = s.snapshot?.table.settings;
    String? disabledNote;
    if (settings != null && !settings.chatEnabled) {
      disabledNote = l10n.chatDisabled;
    } else if (settings != null &&
        !s.isPlayer &&
        s.identity?.role == 'spectator' &&
        !settings.spectatorChat) {
      disabledNote = l10n.chatSpectatorsOff;
    } else if (s.lastError?.code == 'muted') {
      disabledNote = l10n.chatMuted;
    }

    return Column(
      children: [
        Expanded(
          child: lines.isEmpty
              ? Center(
                  child: Text(
                    l10n.chatEmpty,
                    key: const Key('chat-empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.mutedForeground),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: lines.length,
                  itemBuilder: (context, i) {
                    final line = lines[lines.length - 1 - i];
                    final isAdmin = line.kind == 'admin';
                    final isSystem =
                        line.author == null || line.kind == 'system';
                    final color = isSystem
                        ? theme.colorScheme.mutedForeground
                        : HSLColor.fromAHSL(
                            1,
                            nameHue(line.author!),
                            0.6,
                            theme.colorScheme.brightness == Brightness.dark
                                ? 0.7
                                : 0.4,
                          ).toColor();
                    final muted = theme.colorScheme.mutedForeground;
                    final time = TextSpan(
                      text: formatClock(line.ts),
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        fontFamily: monoFont,
                      ),
                    );
                    return Container(
                      color: isAdmin ? theme.colorScheme.muted : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      // Selectable so a line can be picked up and copied
                      // (a link someone posted, a name, the whole message).
                      child: SelectableText.rich(
                        TextSpan(
                          children: [
                            if (isSystem) ...[
                              time,
                              const TextSpan(text: '  '),
                            ] else ...[
                              TextSpan(
                                text: _authorLabel(l10n, line),
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const TextSpan(text: '  '),
                              time,
                              const TextSpan(text: '\n'),
                            ],
                            ...cardSpans(
                              line.text,
                              style: isSystem ? TextStyle(color: muted) : null,
                            ),
                          ],
                        ),
                        style: const TextStyle(fontSize: 14, height: 1.45),
                      ),
                    );
                  },
                ),
        ),
        _PanelFooter(
          child: disabledNote != null
              ? Text(
                  disabledNote,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.mutedForeground,
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('chat-input'),
                        controller: _controller,
                        focusNode: widget.focusNode,
                        placeholder: Text(l10n.chatPlaceholder),
                        maxLength: 300,
                        onSubmitted: (_) {
                          _send();
                          widget.focusNode.requestFocus();
                        },
                      ),
                    ),
                    if (widget.onSay != null) ...[
                      const Gap(4),
                      Tooltip(
                        tooltip: TooltipContainer(child: Text(l10n.sayButton))
                            .call,
                        child: GhostButton(
                          key: const Key('chat-say'),
                          density: ButtonDensity.icon,
                          onPressed: widget.onSay,
                          child: const Icon(LucideIcons.smile),
                        ),
                      ),
                    ],
                    const Gap(4),
                    GhostButton(
                      density: ButtonDensity.icon,
                      onPressed: _send,
                      child: const Icon(LucideIcons.send),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class HandLog extends ConsumerWidget {
  const HandLog({super.key, required this.session, this.onReplay});

  final TableSessionState session;

  /// Opens the hand replay (null when no hands can be loaded yet).
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final chipDisplay = ref.watch(chipDisplayProvider);
    final bigBlind = session.snapshot?.table.settings.bigBlind ?? 0;
    String amount(int v) =>
        formatAmount(v, mode: chipDisplay, bigBlind: bigBlind, locale: locale);
    final lines = <(int, String, GameEvent)>[];
    for (final e in session.log) {
      final text = logLineText(
        l10n,
        e,
        mySeat: session.mySeat,
        locale: locale,
        amount: amount,
      );
      if (text != null) lines.add((e.event.ts, text, e.event));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: lines.isEmpty
              ? Center(
                  child: Text(
                    l10n.logEmpty,
                    style: TextStyle(color: theme.colorScheme.mutedForeground),
                  ),
                )
              : ListView.builder(
                  reverse: true,
                  itemCount: lines.length,
                  itemBuilder: (context, i) {
                    final (ts, text, event) = lines[lines.length - 1 - i];
                    // Where a hand or a street begins stands out, and so
                    // does who won.
                    final opens =
                        event.kind == 'hand_started' ||
                        event.kind == 'street_dealt';
                    return _PanelRow(
                      highlight: opens,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          SizedBox(
                            width: 52,
                            child: Text(
                              formatClock(ts),
                              style: TextStyle(
                                color: theme.colorScheme.mutedForeground,
                                fontSize: 12,
                                fontFamily: monoFont,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: cardSpans(
                                  text,
                                  blackSuit: theme.colorScheme.foreground,
                                ),
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: opens || event.kind == 'pot_awarded'
                                    ? FontWeight.w600
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        _PanelFooter(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlineButton(
                key: const Key('log-replay'),
                size: ButtonSize.small,
                leading: const Icon(LucideIcons.rotateCcw),
                onPressed: onReplay,
                child: Text(l10n.replayOpen),
              ),
              OutlineButton(
                key: const Key('log-export-text'),
                size: ButtonSize.small,
                leading: const Icon(LucideIcons.download),
                onPressed: lines.isEmpty
                    ? null
                    : () {
                        FileSaver.create().saveText(
                          'showdown-${session.snapshot?.table.id ?? 'table'}.txt',
                          lines
                              .map((l) => '${formatClock(l.$1)} ${l.$2}')
                              .join('\n'),
                        );
                        showToast(
                          context: context,
                          location: ToastLocation.bottomCenter,
                          builder: (context, overlay) =>
                              SurfaceCard(child: Text(l10n.logExported)),
                        );
                      },
                child: Text(l10n.logExportText),
              ),
              OutlineButton(
                key: const Key('log-export-json'),
                size: ButtonSize.small,
                leading: const Icon(LucideIcons.fileJson),
                onPressed: session.log.isEmpty
                    ? null
                    : () {
                        FileSaver.create().saveText(
                          'showdown-${session.snapshot?.table.id ?? 'table'}.json',
                          jsonEncode([
                            for (final e in session.log)
                              {
                                'hand': e.handNumber,
                                'names': {
                                  for (final n in e.names.entries)
                                    '${n.key}': n.value,
                                },
                                'event': e.event.toJson(),
                              },
                          ]),
                          mimeType: 'application/json',
                        );
                        showToast(
                          context: context,
                          location: ToastLocation.bottomCenter,
                          builder: (context, overlay) =>
                              SurfaceCard(child: Text(l10n.logExported)),
                        );
                      },
                child: Text(l10n.logExportJson),
              ),
              OutlineButton(
                size: ButtonSize.small,
                leading: const Icon(LucideIcons.copy),
                onPressed: lines.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(
                          ClipboardData(
                            text: lines
                                .map((l) => '${formatClock(l.$1)} ${l.$2}')
                                .join('\n'),
                          ),
                        );
                        showToast(
                          context: context,
                          location: ToastLocation.bottomCenter,
                          builder: (context, overlay) =>
                              SurfaceCard(child: Text(l10n.logCopied)),
                        );
                      },
                child: Text(l10n.logCopy),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TableLeaderboard extends ConsumerStatefulWidget {
  const TableLeaderboard({
    super.key,
    required this.tableId,
    required this.snapshot,
    this.token,
  });

  final String tableId;
  final Snapshot? snapshot;

  /// The caller's session token, or the host's admin token: the all-time
  /// standings are read over REST and need one. Null for a client that has
  /// neither yet, which only shows the live round.
  final String? token;

  @override
  ConsumerState<TableLeaderboard> createState() => _TableLeaderboardState();
}

class _TableLeaderboardState extends ConsumerState<TableLeaderboard> {
  /// The table state the standings were last read at. A round ending or a
  /// new one opening is exactly when the record changes, and the only time
  /// it does — so that is when it is read again.
  String? _readAt;
  bool _exporting = false;

  /// The board the viewer picked; null follows the default (this session
  /// when it has anything, all time otherwise).
  _BoardScope? _scope;

  /// The colour slot of every player in the chart: their place on the
  /// all-time board while that is one of the eight colours, else the first
  /// colour no other drawn line uses — so switching between session and all
  /// time does not repaint anybody.
  int Function(String) _colourSlots(
    List<AllTimeEntry> allTime,
    List<NetSeries> shown,
  ) {
    const colours = 8;
    final order = {
      for (var i = 0; i < allTime.length; i++)
        standingsNameKey(allTime[i].name): i,
    };
    final slots = <String, int>{};
    final taken = <int>{};
    for (final s in shown) {
      final k = standingsNameKey(s.name);
      final pref = order[k];
      if (pref != null && pref < colours && taken.add(pref)) slots[k] = pref;
    }
    for (final s in shown) {
      final k = standingsNameKey(s.name);
      if (slots.containsKey(k)) continue;
      var slot = 0;
      while (taken.contains(slot) && slot < colours - 1) {
        slot++;
      }
      taken.add(slot);
      slots[k] = slot;
    }
    return (name) => slots[standingsNameKey(name)] ?? 0;
  }

  StandingsKey? get _key {
    final token = widget.token;
    return token == null ? null : (tableId: widget.tableId, token: token);
  }

  /// Re-reads the record when the table has ended a round or started a new
  /// one since the last read.
  void _refreshOnStateChange() {
    final state = widget.snapshot?.table.state;
    final key = _key;
    if (state == null || key == null || state == _readAt) return;
    final first = _readAt == null;
    _readAt = state;
    if (first) return; // the first read is the provider's own
    Future.microtask(() {
      if (mounted) ref.invalidate(tableStandingsProvider(key));
    });
  }

  Future<void> _export(TableStandings? standings) async {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final snapshot = widget.snapshot;
    final bigBlind = snapshot?.table.settings.bigBlind ?? 0;
    final chipDisplay = ref.read(chipDisplayProvider);
    final tableName = snapshot?.table.name ?? standings?.tableName ?? '';
    // An ended table's live list *is* its newest finished round, which the
    // rounds below already carry: printing it twice would read as two.
    final current = snapshot?.table.state == 'ended'
        ? const <LeaderboardEntry>[]
        : snapshot?.leaderboard ?? const <LeaderboardEntry>[];
    setState(() => _exporting = true);
    try {
      final bytes = await buildLeaderboardPdf(
        tableName: tableName,
        standings: standings,
        current: current,
        amount: (v) => formatAmount(
          v,
          mode: chipDisplay,
          bigBlind: bigBlind,
          locale: locale,
        ),
        date: (ts) => formatDate(ts, locale),
        texts: LeaderboardPdfTexts(
          title: l10n.lbPdfTitle,
          generated: l10n.lbPdfGenerated(
            '${formatDate(DateTime.now().millisecondsSinceEpoch, locale)} '
            '${formatClock(DateTime.now().millisecondsSinceEpoch)}',
          ),
          allTime: l10n.lbAllTime,
          allTimeNote: l10n.lbPdfAllTimeNote,
          thisRound: l10n.thisRound,
          round: l10n.lbRoundTitle,
          hands: l10n.lastRoundHands,
          noRounds: l10n.lbPdfNoRounds,
          colRank: l10n.lbColRank,
          colPlayer: l10n.lbColPlayer,
          colRounds: l10n.lbColRounds,
          colWins: l10n.lbColWins,
          colNet: l10n.lbColNet,
          colStack: l10n.lbColStack,
          colHands: l10n.lbColHands,
          colHandsWon: l10n.lbColHandsWon,
          colBiggestPot: l10n.lbBiggestPot,
          bot: l10n.lbBot,
          chartTitle: l10n.lbChartTitle,
          biggestPot: l10n.lbBiggestPotLine,
        ),
      );
      FileSaver.create().saveBytes(
        'showdown-${widget.tableId}-leaderboard.pdf',
        bytes,
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      showToast(
        context: context,
        location: ToastLocation.bottomCenter,
        builder: (context, overlay) =>
            SurfaceCard(child: Text(l10n.lbExported)),
      );
    } on Object {
      if (!mounted) return;
      showToast(
        context: context,
        location: ToastLocation.bottomCenter,
        builder: (context, overlay) =>
            SurfaceCard(child: Text(l10n.lbExportFailed)),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final chipDisplay = ref.watch(chipDisplayProvider);
    final snapshot = widget.snapshot;
    final bigBlind = snapshot?.table.settings.bigBlind ?? 0;
    final entries = snapshot?.leaderboard ?? const <LeaderboardEntry>[];
    // While the table sits ended the live list is that round's standing;
    // the section only earns its place once a new round has started.
    final last = snapshot?.table.state == 'ended' ? null : snapshot?.lastRound;
    final avatars = {
      for (final sv in snapshot?.seats ?? const <SeatView>[])
        if (sv.player != null) sv.player!.name: sv.player!.avatar,
    };
    String amount(int v) =>
        formatAmount(v, mode: chipDisplay, bigBlind: bigBlind, locale: locale);
    final muted = TextStyle(
      fontSize: 11,
      color: theme.colorScheme.mutedForeground,
    );

    final key = _key;
    _refreshOnStateChange();
    final standings = key == null
        ? const AsyncValue<TableStandings?>.data(null)
        : ref.watch(tableStandingsProvider(key));
    final record = standings.value;

    // The round being played counts right away, provisionally: the board
    // moves hand by hand instead of waiting for the round to end. An ended
    // table's live list is the round just recorded, so it is not added
    // twice.
    final state = snapshot?.table.state;
    final rounds = record?.rounds ?? const <RoundStanding>[];
    final live = state == null || state == 'ended'
        ? const <LeaderboardEntry>[]
        : entries;
    final liveRound = (rounds.isEmpty ? 0 : rounds.last.index) + 1;
    final hasLive = liveRoundHasPlay(live);
    final sessionFrom = record?.sessionFrom ?? 0;
    final sessionRounds = sessionFrom == 0
        ? const <RoundStanding>[]
        : [
            for (final r in rounds)
              if (r.index >= sessionFrom) r,
          ];
    // Tonight first when tonight has anything; the whole record otherwise.
    final scope =
        _scope ??
        (sessionRounds.isNotEmpty || hasLive
            ? _BoardScope.session
            : _BoardScope.allTime);
    final inSession = scope == _BoardScope.session;
    final scopeRounds = inSession ? sessionRounds : rounds;
    final board = withLiveRound(
      inSession
          ? record?.session ?? const <AllTimeEntry>[]
          : record?.allTime ?? const <AllTimeEntry>[],
      live,
      liveRound: liveRound,
      avatars: avatars,
    );
    final chartRounds = [
      for (final r in scopeRounds) r.index,
      if (hasLive) liveRound,
    ];
    final series = netSeries(board, chartRounds, top: chartTopPlayers);
    final slotOf = _colourSlots(
      withLiveRound(
        record?.allTime ?? const <AllTimeEntry>[],
        live,
        liveRound: liveRound,
      ),
      series,
    );

    Widget inset(Widget child, {double top = 0, double bottom = 0}) => Padding(
      padding: EdgeInsets.fromLTRB(16, top, 16, bottom),
      child: child,
    );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // The table's own record, which survives the restart that puts every
        // stack back to the start money. It is what a group playing all
        // evening on one table actually keeps.
        if (rounds.isNotEmpty || hasLive)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                for (final (s, label) in [
                  (_BoardScope.session, l10n.lbScopeSession),
                  (_BoardScope.allTime, l10n.lbAllTime),
                ]) ...[
                  if (s == scope)
                    SecondaryButton(
                      key: Key('leaderboard-scope-${s.name}'),
                      size: ButtonSize.small,
                      onPressed: () {},
                      child: Text(label),
                    )
                  else
                    GhostButton(
                      key: Key('leaderboard-scope-${s.name}'),
                      size: ButtonSize.small,
                      onPressed: () => setState(() => _scope = s),
                      child: Text(label),
                    ),
                  const Gap(6),
                ],
              ],
            ),
          )
        else
          _LeaderboardSection(label: l10n.lbAllTime),
        if (standings.isLoading && record == null)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(),
                ),
              ],
            ),
          )
        else if (standings.hasError && record == null) ...[
          inset(Text(l10n.lbAllTimeFailed, style: muted), top: 8),
          const Gap(4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: GhostButton(
                key: const Key('leaderboard-retry'),
                size: ButtonSize.small,
                onPressed: () => ref.invalidate(tableStandingsProvider(key!)),
                child: Text(l10n.lbRetry),
              ),
            ),
          ),
        ] else if (board.isEmpty)
          inset(
            Text(
              inSession ? l10n.lbSessionNote(0) : l10n.lbAllTimeEmpty,
              style: muted,
            ),
            top: 8,
            bottom: 12,
          )
        else ...[
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.border),
              ),
            ),
            child: Text(
              [
                inSession
                    ? l10n.lbSessionNote(scopeRounds.length)
                    : l10n.lbAllTimeNote(scopeRounds.length),
                if (hasLive) l10n.lbIncludesLive,
              ].join(' · '),
              style: muted,
            ),
          ),
          for (var i = 0; i < board.length; i++)
            _AllTimeRow(
              key: Key('alltime-row-$i'),
              index: i,
              e: board[i],
              amount: amount,
              muted: muted,
              onTap: () => showPlayerStandings(
                context,
                entry: board[i],
                amount: amount,
                liveRound: hasLive ? liveRound : null,
              ),
            ),
          inset(
            Text(l10n.lbPlayerDetailsHint, style: muted),
            top: 8,
            bottom: 8,
          ),

          // How the evening went, not only where it ended: from the second
          // point on there is a line to draw.
          if (chartRounds.length >= 2) ...[
            _LeaderboardSection(label: l10n.lbChartTitle),
            if (board.length > chartTopPlayers)
              inset(
                Text(l10n.lbChartTop(chartTopPlayers), style: muted),
                top: 8,
              ),
            inset(
              top: 8,
              bottom: 12,
              NetChart(
                labels: [
                  for (final r in chartRounds)
                    hasLive && r == liveRound ? l10n.lbLiveRound : '$r',
                ],
                series: series,
                slotOf: slotOf,
                amount: amount,
                liveLast: hasLive,
              ),
            ),
          ],
          if (scopeRounds.isNotEmpty) ...[
            _LeaderboardSection(label: l10n.lbRounds),
            for (final r in scopeRounds.reversed)
              _PanelRow(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: RoundSummaryRow(round: r, amount: amount, muted: muted),
              ),
          ],
        ],
        // The round that finished before this one: the stacks and statistics
        // below were reset when the new round opened.
        if (last != null) ...[
          _LeaderboardSection(
            label:
                '${l10n.lastRoundTitle} · ${l10n.lastRoundHands(last.hands)}',
          ),
          for (var i = 0; i < last.standings.length; i++)
            _LeaderboardRow(
              index: i,
              e: last.standings[i],
              avatars: avatars,
              amount: amount,
              muted: muted,
            ),
        ],
        _LeaderboardSection(label: l10n.thisRound),
        for (var i = 0; i < entries.length; i++)
          _LeaderboardRow(
            index: i,
            e: entries[i],
            avatars: avatars,
            amount: amount,
            muted: muted,
          ),

        // Always available, whatever is on screen: an empty table prints an
        // empty board, which is still an answer.
        inset(
          Align(
            alignment: Alignment.centerLeft,
            child: OutlineButton(
              key: const Key('leaderboard-export-pdf'),
              size: ButtonSize.small,
              leading: const Icon(LucideIcons.fileDown),
              onPressed: _exporting ? null : () => _export(record),
              child: Text(l10n.lbExportPdf),
            ),
          ),
          top: 12,
          bottom: 16,
        ),
      ],
    );
  }
}

/// Which board the leaderboard shows.
enum _BoardScope { session, allTime }

/// One player's totals across the rounds of the board; tapping opens their
/// whole record.
class _AllTimeRow extends StatelessWidget {
  const _AllTimeRow({
    super.key,
    required this.index,
    required this.e,
    required this.amount,
    required this.muted,
    required this.onTap,
  });

  final int index;
  final AllTimeEntry e;
  final String Function(int) amount;
  final TextStyle muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _row(context),
    ),
  );

  Widget _row(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return _PanelRow(
      child: Row(
        children: [
          SizedBox(width: 22, child: Text('${index + 1}.', style: muted)),
          PlayerAvatar(index: e.avatar, size: 28),
          const Gap(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        e.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (e.bot) ...[
                      const Gap(4),
                      Text('(${l10n.lbBot})', style: muted),
                    ],
                  ],
                ),
                Row(
                  children: [
                    Text(l10n.lbRoundsPlayed(e.rounds), style: muted),
                    const Gap(10),
                    Icon(
                      LucideIcons.trophy,
                      size: 11,
                      color: theme.colorScheme.mutedForeground,
                    ),
                    const Gap(3),
                    Text(l10n.lbRoundsWon(e.wins), style: muted),
                    const Gap(10),
                    Icon(
                      LucideIcons.coins,
                      size: 11,
                      color: theme.colorScheme.mutedForeground,
                    ),
                    const Gap(3),
                    Text(amount(e.biggestPot), style: muted),
                  ],
                ),
              ],
            ),
          ),
          Text(
            e.net > 0 ? '+${amount(e.net)}' : amount(e.net),
            style: TextStyle(
              fontFamily: monoFont,
              fontWeight: FontWeight.w600,
              color: e.net > 0
                  ? theme.colorScheme.primary
                  : e.net < 0
                  ? theme.colorScheme.destructive
                  : theme.colorScheme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading inside the leaderboard (last round / this round).
class _LeaderboardSection extends StatelessWidget {
  const _LeaderboardSection({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _PanelRow(
      highlight: true,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: scheme.mutedForeground,
        ),
      ),
    );
  }
}

/// One player's line in the leaderboard.
class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.index,
    required this.e,
    required this.avatars,
    required this.amount,
    required this.muted,
  });

  final int index;
  final LeaderboardEntry e;
  final Map<String, int> avatars;
  final String Function(int) amount;
  final TextStyle muted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return _PanelRow(
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              (e.place ?? 0) > 0 ? l10n.placeLabel(e.place!) : '${index + 1}.',
              style: (e.place ?? 0) > 0
                  ? muted.copyWith(fontWeight: FontWeight.w700)
                  : muted,
            ),
          ),
          PlayerAvatar(index: avatars[e.name] ?? 0, size: 28),
          const Gap(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    Tooltip(
                      tooltip: TooltipContainer(child: Text(l10n.lbHandsWon))
                          .call,
                      child: Icon(
                        LucideIcons.trophy,
                        size: 11,
                        color: theme.colorScheme.mutedForeground,
                      ),
                    ),
                    const Gap(3),
                    Text('${e.handsWon}', style: muted),
                    const Gap(10),
                    Tooltip(
                      tooltip: TooltipContainer(child: Text(l10n.lbBiggestPot))
                          .call,
                      child: Icon(
                        LucideIcons.coins,
                        size: 11,
                        color: theme.colorScheme.mutedForeground,
                      ),
                    ),
                    const Gap(3),
                    Text(amount(e.biggestPot), style: muted),
                    if ((e.handsPlayed ?? 0) > 0) ...[
                      const Gap(10),
                      Tooltip(
                        tooltip: TooltipContainer(child: Text(l10n.lbVpip))
                            .call,
                        child: Icon(
                          LucideIcons.flame,
                          size: 11,
                          color: theme.colorScheme.mutedForeground,
                        ),
                      ),
                      const Gap(3),
                      Text(
                        '${(100 * (e.vpipHands ?? 0) / e.handsPlayed!).round()}%',
                        style: muted,
                      ),
                      const Gap(10),
                      Tooltip(
                        tooltip: TooltipContainer(child: Text(l10n.lbShowdowns))
                            .call,
                        child: Icon(
                          LucideIcons.swords,
                          size: 11,
                          color: theme.colorScheme.mutedForeground,
                        ),
                      ),
                      const Gap(3),
                      Text(
                        '${e.showdownsWon ?? 0}/${e.showdowns ?? 0}',
                        style: muted,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Gap(8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount(e.stack),
                style: const TextStyle(fontFamily: monoFont),
              ),
              Text(
                (e.net > 0 ? '+' : '') + amount(e.net),
                style: TextStyle(
                  fontFamily: monoFont,
                  fontSize: 12,
                  color: e.net > 0
                      ? theme.colorScheme.primary
                      : (e.net < 0
                            ? theme.colorScheme.destructive
                            : theme.colorScheme.mutedForeground),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _pageTitle(AppLocalizations l10n, SettingsPage page) => switch (page) {
  SettingsPage.voice => l10n.settingsVoiceVideo,
  SettingsPage.preferences => l10n.menuPreferences,
  SettingsPage.table => l10n.menuTable,
  SettingsPage.hostControls => l10n.hostControls,
  SettingsPage.hostRules => l10n.settingsTableRules,
  SettingsPage.hostPlayers => l10n.adminPlayers,
  SettingsPage.hostChat => l10n.hostChat,
  SettingsPage.hostHands => l10n.adminTabHands,
};

/// The root of the Settings tab: one row per page, grouped in cards; the
/// profile and the host's pages have their own.
class _SettingsMenu extends ConsumerWidget {
  const _SettingsMenu({
    required this.isPlayer,
    required this.host,
    required this.onOpen,
  });

  final bool isPlayer;
  final bool host;
  final ValueChanged<SettingsPage> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    _MenuRow page(
      SettingsPage page,
      IconData icon,
      String title,
      String subtitle, {
      required String keyName,
    }) => _MenuRow(
      key: Key('settings-$keyName'),
      icon: icon,
      title: title,
      subtitle: subtitle,
      onPressed: () => onOpen(page),
    );
    // The profile, on the instances that have them: the same sheet the
    // person in the app bar opens elsewhere.
    final accounts = ref.watch(accountsEnabledProvider).value == true;
    final account = accounts ? ref.watch(accountProvider).value : null;
    // Friends: who is asking, who is playing, who to invite.
    final waiting = account == null
        ? 0
        : ref.watch(friendsProvider).value?.waiting ?? 0;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MenuCard(
            rows: [
              if (isPlayer)
                page(
                  SettingsPage.voice,
                  LucideIcons.headphones,
                  l10n.settingsVoiceVideo,
                  l10n.settingsVoiceVideoHint,
                  keyName: 'voice',
                ),
              page(
                SettingsPage.preferences,
                LucideIcons.slidersHorizontal,
                l10n.menuPreferences,
                l10n.settingsPreferencesHint,
                keyName: 'preferences',
              ),
              page(
                SettingsPage.table,
                LucideIcons.armchair,
                l10n.menuTable,
                l10n.settingsTableHint,
                keyName: 'table',
              ),
            ],
          ),
          if (accounts)
            _MenuCard(
              title: l10n.accountMenu,
              rows: [
                _MenuRow(
                  key: const Key('settings-account'),
                  icon: account == null
                      ? LucideIcons.user
                      : LucideIcons.userCheck,
                  title: account == null
                      ? l10n.accountSignIn
                      : '@${account.handle}',
                  subtitle: account == null
                      ? l10n.accountGuestHint
                      : l10n.accountMenuHint,
                  onPressed: () => account == null
                      ? showAccountDialog(context)
                      : showAccountSheet(context),
                ),
                if (account != null) ...[
                  _MenuRow(
                    key: const Key('settings-friends'),
                    icon: LucideIcons.users,
                    title: l10n.friendsOpen,
                    subtitle: l10n.friendsMenuHint,
                    count: waiting,
                    onPressed: () => showFriendsDialog(context),
                  ),
                  // The record itself: the same dialog the profile sheet
                  // opens.
                  _MenuRow(
                    key: const Key('settings-stats'),
                    icon: LucideIcons.chartNoAxesColumn,
                    title: l10n.statsOpen,
                    subtitle: l10n.statsMenuHint,
                    onPressed: () => showStatsDialog(context),
                  ),
                ],
              ],
            ),
          if (host)
            _MenuCard(
              title: l10n.tabAdmin,
              rows: [
                page(
                  SettingsPage.hostControls,
                  LucideIcons.play,
                  l10n.hostControls,
                  l10n.hostControlsHint,
                  keyName: 'host-controls',
                ),
                page(
                  SettingsPage.hostRules,
                  LucideIcons.listChecks,
                  l10n.settingsTableRules,
                  l10n.settingsTableRulesHint,
                  keyName: 'host-rules',
                ),
                page(
                  SettingsPage.hostPlayers,
                  LucideIcons.users,
                  l10n.adminPlayers,
                  l10n.hostPlayersHint,
                  keyName: 'host-players',
                ),
                page(
                  SettingsPage.hostChat,
                  LucideIcons.messageSquareOff,
                  l10n.hostChat,
                  l10n.hostChatHint,
                  keyName: 'host-chat',
                ),
                page(
                  SettingsPage.hostHands,
                  LucideIcons.history,
                  l10n.adminTabHands,
                  l10n.hostHandsHint,
                  keyName: 'host-hands',
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Rows of the settings menu in one bordered card, under an optional title.
class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.rows, this.title});

  final String? title;
  final List<_MenuRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.mutedForeground,
                ),
              ),
            ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: theme.colorScheme.card,
              borderRadius: theme.borderRadiusLg,
            ),
            // Over the rows, so that a hovered one does not cut the frame.
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.border),
              borderRadius: theme.borderRadiusLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0) const Divider(),
                  row,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One entry of the settings menu.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onPressed,
    this.count = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  /// Something waits behind this row (friend requests).
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GhostButton(
      onPressed: onPressed,
      alignment: Alignment.centerLeft,
      leading: Icon(icon, size: 18, color: scheme.mutedForeground),
      trailing: count > 0
          ? PrimaryBadge(child: Text('$count'))
          : Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: scheme.mutedForeground,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: TextStyle(color: scheme.foreground)),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: scheme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

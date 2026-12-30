import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/l10n.dart';
import '../../../app/preferences.dart';
import '../../../app/theme.dart';
import '../../../core/formatting.dart';
import '../../../core/strength.dart';
import '../../../protocol/protocol.dart';
import '../../../shared/board_notes.dart';
import '../../../shared/kbd_hint.dart';
import '../../../shared/shown_cards_icon.dart';
import '../action_model.dart';
import '../shortcuts.dart';

/// Callbacks the action bar needs from the session.
class ActionCallbacks {
  const ActionCallbacks({
    required this.act,
    required this.rebuy,
    required this.sitOut,
    required this.sitIn,
    required this.showCards,
    this.preAction,
    this.rabbitHunt,
    this.straddle,
    this.runTwice,
  });

  /// Arms or disarms the straddle (table setting allow_straddle).
  final ValueChanged<bool>? straddle;

  /// Answers the run-it-twice vote.
  final ValueChanged<bool>? runTwice;

  final void Function(String kind, {int? amount}) act;
  final VoidCallback rebuy;
  final VoidCallback sitOut;
  final VoidCallback sitIn;

  /// Shows the hole cards: "both", "first" or "second".
  final void Function(String which) showCards;
  final void Function(String kind)? preAction;
  final VoidCallback? rabbitHunt;
}

/// The player's controls. The bottom row is always the three action buttons,
/// Fold, Check or Call and Bet/Raise, equally wide, equally neutral and
/// disabled off turn; Raise unfolds the presets and the amount right above
/// them and turns green, being the button that sends it. The pre-actions,
/// straddle, rebuy and sit out share the top row; the result controls
/// (run it twice, show cards, rabbit hunt) take a row in between while the
/// hand is over for the viewer.
/// Keyboard shortcuts are dispatched by the page through [ActionBarState].
class ActionBar extends StatefulWidget {
  const ActionBar({
    super.key,
    required this.snapshot,
    required this.callbacks,
    required this.isPlayer,
    required this.myStatus,
    this.heldShortcut,
    required this.textFieldFocusChanged,
    this.chipDisplay = ChipDisplay.coins,
    this.shown = const [],
    this.handLine,
    this.potOdds = false,
    this.strength,
    this.notes = const [],
    this.onRankings,
  });

  final Snapshot? snapshot;
  final ActionCallbacks callbacks;
  final bool isPlayer;
  final String? myStatus;

  /// The hold shortcut whose key is down right now; its cap fills up.
  final ShortcutAction? heldShortcut;

  /// Coins or big blinds for every amount, including the raise input.
  final ChipDisplay chipDisplay;

  /// "Your hand: …" shown at the bottom when the preference says so.
  final String? handLine;

  /// Show the price of a call against the pot it would win (preference).
  final bool potOdds;

  /// What the server says about the viewer's hand this turn, when they
  /// asked for it. Null hides the panel; an answer without an `advice`
  /// leaves the price standing on its own.
  final Strength? strength;

  /// The board read back in words — what it threatens, what is still to
  /// come. They sit with the advice when there is advice, because they are
  /// what its percentage means; under the hand otherwise.
  final List<HandNote> notes;

  /// Opens the hand rankings from the advice box. While the box is up it
  /// names the hand instead of the line under the buttons, so it carries
  /// that line's way into the rankings too.
  final VoidCallback? onRankings;

  /// How long the action buttons stay disabled after the turn arrives, so
  /// a click aimed at something that was under the pointer a moment ago
  /// cannot fold or call by accident.
  static const armDelay = Duration(milliseconds: 400);

  /// Which of the viewer's cards are already shown this hand.
  final List<bool> shown;

  /// Called when the amount input gains/loses focus (shortcut suppression).
  final ValueChanged<bool> textFieldFocusChanged;

  @override
  State<ActionBar> createState() => ActionBarState();
}

class ActionBarState extends State<ActionBar> {
  bool _raiseOpen = false;
  int _amount = 0;
  String? _notice;
  var _amountController = TextEditingController();
  final _amountFocus = FocusNode();

  /// Every raise panel gets a controller of its own. The text field keeps
  /// listening to the controller it was given after it is disposed, so a
  /// field of an earlier panel would keep reporting our programmatic
  /// changes as input, through a closure holding that turn's raise range,
  /// and clamp the new amount to it. The old controller (and with it the
  /// stale listener) goes once the frame that drops the old field is done.
  void _freshController() {
    final old = _amountController;
    _amountController = TextEditingController(text: old.text);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  ActionBarModel? get _model =>
      widget.snapshot == null ? null : ActionBarModel.from(widget.snapshot!);

  @override
  void initState() {
    super.initState();
    _amountFocus.addListener(
      () => widget.textFieldFocusChanged(_amountFocus.hasFocus),
    );
  }

  /// When the turn arrived; the action buttons ignore presses for
  /// [armDelay] after that, so a click aimed at something else that was
  /// under the pointer a moment ago cannot fold or call by accident.
  Timer? _armTimer;
  bool _armed = true;

  @override
  void didUpdateWidget(covariant ActionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final m = _model;
    final wasTurn =
        oldWidget.snapshot != null &&
        ActionBarModel.from(oldWidget.snapshot!) != null;
    if (m != null && !wasTurn) {
      _armed = false;
      _armTimer?.cancel();
      _armTimer = Timer(ActionBar.armDelay, () {
        if (mounted) setState(() => _armed = true);
      });
    } else if (m == null) {
      _armTimer?.cancel();
      _armed = true;
    }
    // The chosen amount belongs to the turn it was picked in: once the turn
    // is over, or the street or the hand has moved on, the raise control
    // starts from the minimum again instead of, say, last street's all-in.
    final oldSnap = oldWidget.snapshot;
    final newSnap = widget.snapshot;
    if (m == null ||
        oldSnap?.hand?.street != newSnap?.hand?.street ||
        oldSnap?.table.handNumber != newSnap?.table.handNumber) {
      _amount = 0;
    }
    if (m == null || !m.canRaise) {
      if (_raiseOpen) setState(() => _raiseOpen = false);
      return;
    }
    if (_raiseOpen) {
      final clamped = m.clamp(_amount);
      if (clamped != _amount) _setAmount(clamped, notice: false);
    }
  }

  @override
  void dispose() {
    _armTimer?.cancel();
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  /// Sends an action; the amount picked for it does not outlive the turn.
  void _act(String kind, {int? amount}) {
    _amount = 0;
    widget.callbacks.act(kind, amount: amount);
  }

  // ---- keyboard entry points -------------------------------------------------------------

  /// Folds; when a check is free the player is asked first (a fold would
  /// throw the hand away for nothing).
  void fold() {
    final m = _model;
    if (m == null || !m.canFold) return;
    if (m.canCheck) {
      _confirmFold();
      return;
    }
    _act('fold');
  }

  Future<void> _confirmFold() async {
    final l10n = context.l10n;
    final choice = await showOverlay<String>(
      context,
      const DialogConfiguration(),
      builder: (context) => AlertDialog(
        title: Text(l10n.foldCheckTitle),
        content: Text(l10n.foldCheckBody),
        actions: [
          PrimaryButton(
            key: const Key('fold-check-instead'),
            onPressed: () => closeOverlay<String>(context, 'check'),
            child: Text(l10n.foldCheckInstead),
          ),
          DestructiveButton(
            key: const Key('fold-anyway'),
            onPressed: () => closeOverlay<String>(context, 'fold'),
            child: Text(l10n.foldAnyway),
          ),
        ],
      ),
    ).future;
    if (!mounted || choice == null) return;
    final m = _model;
    if (m == null) return;
    if (choice == 'check' && m.canCheck) {
      _act('check');
    } else if (choice == 'fold' && m.canFold) {
      _act('fold');
    }
  }

  void checkOrCall() {
    final m = _model;
    if (m == null) return;
    if (m.canCheck) {
      _act('check');
    } else if (m.canCall) {
      _act('call');
    }
  }

  /// Opens the raise panel and puts the caret into the amount field, so the
  /// number can be typed; Esc leaves the field again.
  void focusAmount() {
    final m = _model;
    if (m == null || !m.canRaise) return;
    if (!_raiseOpen) openRaise(focusInput: false);
    _amountFocus.requestFocus();
    _amountController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _amountController.text.length,
    );
  }

  /// Opens the raise panel. The amount field is not focused by default so
  /// that the letter shortcuts (A, 1-4) keep working; N focuses it.
  void openRaise({bool focusInput = false}) {
    final m = _model;
    if (m == null) return;
    if (m.canShoveOnly) {
      // Nothing to pick: the raise key is the all-in, like the button.
      _act('all_in');
      return;
    }
    if (!m.canRaise) return;
    if (!_raiseOpen) _freshController();
    setState(() {
      _raiseOpen = true;
      _notice = null;
      _setAmount(_amount == 0 ? m.raise!.min : m.clamp(_amount), notice: false);
    });
    if (focusInput) {
      _amountFocus.requestFocus();
      _amountController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _amountController.text.length,
      );
    }
  }

  /// Shows one or both hole cards once the hand is over for the viewer.
  void showCards(String which) {
    final you = widget.snapshot?.you;
    if (you == null || !you.canShowCards) return;
    final shown = widget.shown;
    final first = shown.isNotEmpty && shown[0];
    final second = shown.length > 1 && shown[1];
    if (which == 'first' && first) return;
    if (which == 'second' && second) return;
    widget.callbacks.showCards(which);
  }

  /// Looks at the rest of the board after the hand ended early.
  void rabbitHunt() {
    final you = widget.snapshot?.you;
    if (you == null || !you.canRabbitHunt) return;
    widget.callbacks.rabbitHunt?.call();
  }

  /// Arms (or disarms) a pre-action: "check_fold" or "call_any".
  void preAction(String kind) {
    final you = widget.snapshot?.you;
    final snap = widget.snapshot;
    final cb = widget.callbacks.preAction;
    if (you == null || snap == null || cb == null) return;
    // Same rule as the toggles: not on turn and not after folding.
    if (_model != null || _hasFolded(snap, you)) return;
    cb(you.preAction == kind ? 'none' : kind);
  }

  /// Sits out (or back in, when already away).
  void toggleSitOut() {
    switch (widget.myStatus) {
      case 'active':
        widget.callbacks.sitOut();
      case 'sitting_out':
        widget.callbacks.sitIn();
    }
  }

  /// Buys back in after busting, when the table allows it.
  void rebuy() {
    if (widget.snapshot?.you.canRebuy ?? false) widget.callbacks.rebuy();
  }

  void selectAllIn() {
    final m = _model;
    if (m == null || !m.canAllIn) return;
    if (!m.canRaise) {
      // A short call: all-in is immediate since Enter would have nothing to confirm.
      _act('all_in');
      return;
    }
    openRaise(focusInput: false);
    _setAmount(m.raise!.max, notice: false);
  }

  void preset(int index) {
    final m = _model;
    if (m == null || !m.canRaise) return;
    if (!_raiseOpen) openRaise(focusInput: false);
    const fractions = [0.0, 0.5, 0.75, 1.0];
    _setAmount(m.preset(fractions[index.clamp(0, 3)]), notice: false);
  }

  void adjust(int blinds) {
    final m = _model;
    if (m == null || !m.canRaise) return;
    if (!_raiseOpen) openRaise(focusInput: false);
    _setAmount(m.clamp(_amount + blinds * m.bigBlind), notice: false);
  }

  /// Confirms the raise control; returns false when nothing was pending.
  bool confirm() {
    final m = _model;
    if (!_raiseOpen || m == null || !m.canRaise) return false;
    final amount = m.clamp(_parseInput() ?? _amount);
    _act(m.isOpeningBet ? 'bet' : 'raise', amount: amount);
    setState(() => _raiseOpen = false);
    return true;
  }

  /// Closes the raise control; returns false when it was closed already.
  bool cancel() {
    if (!_raiseOpen) return false;
    setState(() {
      _raiseOpen = false;
      _notice = null;
    });
    _amountFocus.unfocus();
    return true;
  }

  bool get raiseOpen => _raiseOpen;

  bool get _bbMode =>
      widget.chipDisplay == ChipDisplay.bigBlinds &&
      (_model?.bigBlind ?? 0) > 0;

  /// Formats an amount in the current display mode.
  String _fmt(int amount) => formatAmount(
    amount,
    mode: widget.chipDisplay,
    bigBlind: _model?.bigBlind ?? 0,
    locale: _locale,
  );

  /// Parses the amount field: chips, or big blinds in BB mode.
  int? _parseInput() {
    final text = _amountController.text;
    if (_bbMode) return parseBigBlinds(text, _model!.bigBlind);
    return int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  /// Text for the amount field in the current mode.
  String _inputText(int amount) => _bbMode
      ? formatBigBlinds(amount, _model!.bigBlind, 'en')
      : amount.toString();

  void _setAmount(int amount, {required bool notice}) {
    final m = _model;
    final clamped = m?.clamp(amount) ?? amount;
    setState(() {
      _amount = clamped;
      _notice = notice && clamped != amount
          ? context.l10n.amountClamped(_fmt(clamped))
          : null;
      final text = _inputText(clamped);
      if (_amountController.text != text) {
        _amountController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    });
  }

  String get _locale => Localizations.localeOf(context).toString();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final m = _model;
    final snap = widget.snapshot;
    final you = snap?.you;
    final sittingOut = widget.myStatus == 'sitting_out';
    final myTurn = m != null;

    Widget content;
    if (snap == null) {
      // No snapshot yet: the welcome has not landed, so there is no role to
      // name. Saying "spectating" here is what makes a player still
      // connecting believe they lost their seat.
      content = const SizedBox.shrink();
    } else if (!widget.isPlayer) {
      content = Center(
        child: Text(
          you?.role == 'admin' ? l10n.roleAdmin : l10n.roleSpectator,
          style: TextStyle(color: theme.colorScheme.mutedForeground),
        ),
      );
    } else if (sittingOut) {
      // Away: the hand is folded on the server; only "I'm back".
      content = Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l10n.sittingOutNotice).muted().small(),
          PrimaryButton(
            key: const Key('sit-in'),
            size: ButtonSize.small,
            onPressed: widget.callbacks.sitIn,
            child: Text(l10n.sitIn),
          ),
        ],
      );
    } else {
      // The three action buttons are always the bottom row (disabled off
      // turn and between hands) so that nothing ever changes meaning under
      // the pointer. The pre-actions, straddle, rebuy and sit out share the
      // top row in a different look; the result controls, while the hand is
      // over for the viewer, take a row in between.
      // Once the viewer has folded, the pre-actions are moot until the next
      // hand, so the toggles are disabled along with the action buttons.
      final folded = !myTurn && _hasFolded(snap, you!);
      // Once the hand is over for the viewer the show-cards and rabbit
      // hunt buttons take the bottom row at full size; otherwise the three
      // action buttons are always there.
      final result = _resultButtons(context, you!);
      final actions = result ?? _turnRows(context, m);
      final rows = <Widget>[
        ?_topRow(context, you, togglesEnabled: !myTurn && !folded),
        ?_resultRow(context, you),
        ?_helpBox(context, sittingOut: sittingOut),
        if (folded && result == null)
          _foldedNotice(context, actions)
        else
          actions,
      ];
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Gap(6),
            row,
          ],
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.card,
        border: Border(top: BorderSide(color: theme.colorScheme.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [content],
      ),
    );
  }

  /// The viewer folded the running hand.
  bool _hasFolded(Snapshot snap, You you) {
    if (snap.hand == null) return false;
    for (final sv in snap.seats) {
      if (sv.seat == you.seat) return sv.player?.folded ?? false;
    }
    return false;
  }

  /// Takes the place of the action buttons while the viewer is out of the
  /// hand. The buttons stay in the tree, invisible and inert, so the bar
  /// keeps exactly their height and nothing jumps; a muted "You folded"
  /// strip fills their footprint and says why nothing can be pressed.
  Widget _foldedNotice(BuildContext context, Widget actions) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.mutedForeground;
    return Stack(
      children: [
        Visibility(
          visible: false,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: actions,
        ),
        Positioned.fill(
          child: Container(
            key: const Key('folded-notice'),
            decoration: BoxDecoration(
              color: theme.colorScheme.muted,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  context.l10n.youFolded,
                  style: TextStyle(color: color),
                ).semiBold(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The top row, left aligned and clearly apart from the action buttons:
  /// check/fold and call any as small check-box style toggles (disabled on
  /// turn and once the viewer has folded), the straddle, rebuy and sit out.
  /// Null when there is nothing to show.
  Widget? _topRow(
    BuildContext context,
    You you, {
    required bool togglesEnabled,
  }) {
    final l10n = context.l10n;
    final enabled = togglesEnabled;
    Widget toggle(String kind, String label, Key key, ShortcutAction action) {
      final on = you.preAction == kind;
      void cb() => widget.callbacks.preAction!(on ? 'none' : kind);
      final icon = _toggleIcon(context, on);
      final content = _withHint(label, action);
      return on
          ? SecondaryButton(
              key: key,
              size: ButtonSize.small,
              onPressed: enabled ? cb : null,
              leading: icon,
              child: content,
            )
          : OutlineButton(
              key: key,
              size: ButtonSize.small,
              onPressed: enabled ? cb : null,
              leading: icon,
              child: content,
            );
    }

    final snap = widget.snapshot!;
    final items = <Widget>[
      // Pre-actions may be armed at any time (also while waiting for the
      // next hand), so the toggles are always there for a seated player.
      if (widget.callbacks.preAction != null) ...[
        toggle(
          'check_fold',
          l10n.preCheckFold,
          const Key('pre-check-fold'),
          ShortcutAction.preCheckFold,
        ),
        toggle(
          'call_any',
          l10n.preCallAny,
          const Key('pre-call-any'),
          ShortcutAction.preCallAny,
        ),
      ],
      // The straddle is armed for the next hand: same row, same look.
      if (snap.table.settings.allowStraddle &&
          widget.callbacks.straddle != null &&
          widget.myStatus == 'active')
        _straddleToggle(context, you),
      if (you.canRebuy) _rebuyButton(context),
      if (widget.myStatus == 'active') _sitOutButton(context),
    ];
    if (items.isEmpty) return null;
    // One line that scrolls sideways on narrow screens, so the toggles
    // never wrap onto a second row.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const Gap(6),
            item,
          ],
        ],
      ),
    );
  }

  /// The help box: the hand, what the board makes of it, and the line to
  /// take when the server has one. It is the only place the help appears,
  /// on turn and off it, so nothing about a player's own cards is ever
  /// said twice in two different places.
  Widget? _helpBox(BuildContext context, {required bool sittingOut}) {
    if (sittingOut) return null;
    final handLine = widget.handLine;
    final strength = widget.strength;
    if (!_HelpBox.hasContent(
      handLine: handLine,
      notes: widget.notes,
      strength: strength,
    )) {
      return null;
    }
    return _HelpBox(
      fmt: _fmt,
      strength: strength,
      notes: widget.notes,
      showOdds: widget.potOdds,
      onRankings: widget.onRankings,
      onExplain: () => showAdviceExplainer(context),
      handLine: handLine,
    );
  }

  /// A button label with its shortcut cap; the cap fills while the key is
  /// held for a hold shortcut, and disappears on screens without a keyboard.
  Widget _withHint(String label, ShortcutAction action) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      KbdHint(
        shortcutLabel(action),
        pad: padLabel(action),
        leadingGap: 6,
        holding: widget.heldShortcut == action,
      ),
    ],
  );

  /// The box of a toggle in the top row; the tick is what is green, the
  /// button itself stays as calm as the others.
  Widget _toggleIcon(BuildContext context, bool on) => Icon(
    on ? LucideIcons.squareCheck : LucideIcons.square,
    size: 14,
    color: on ? Theme.of(context).colorScheme.primary : null,
  );

  Widget _straddleToggle(BuildContext context, You you) {
    final l10n = context.l10n;
    final on = you.straddle ?? false;
    return Tooltip(
      tooltip: TooltipContainer(child: Text(l10n.straddleHint)).call,
      child: (on ? SecondaryButton.new : OutlineButton.new)(
        key: const Key('straddle-toggle'),
        size: ButtonSize.small,
        onPressed: () => widget.callbacks.straddle!(!on),
        leading: _toggleIcon(context, on),
        child: Text(l10n.straddleToggle),
      ),
    );
  }

  /// Rebuy for the table's starting stack; offered when the viewer is broke.
  Widget _rebuyButton(BuildContext context) => SecondaryButton(
    key: const Key('rebuy'),
    size: ButtonSize.small,
    onPressed: widget.callbacks.rebuy,
    leading: const Icon(LucideIcons.coins, size: 14),
    child: _withHint(
      context.l10n.rebuy(_fmt(widget.snapshot!.table.settings.startMoney)),
      ShortcutAction.rebuy,
    ),
  );

  /// "Sit out" at the end of the top row, in the same look as rebuy.
  Widget _sitOutButton(BuildContext context) => SecondaryButton(
    key: const Key('sit-out'),
    size: ButtonSize.small,
    onPressed: widget.callbacks.sitOut,
    leading: const Icon(LucideIcons.armchair, size: 14),
    child: _withHint(context.l10n.sitOut, ShortcutAction.sitOut),
  );

  /// The viewer's turn: presets and amount (when raising) above the three
  /// action buttons.
  /// The action row: live on the viewer's turn (after [armDelay]), shown
  /// disabled otherwise so the layout never jumps.
  Widget _turnRows(BuildContext context, ActionBarModel? m) {
    final l10n = context.l10n;
    final armed = m != null && _armed;
    if (m == null) {
      // Off turn the button still says what the action would be: a bet
      // while nobody has put chips in on this street, a raise after that.
      final opening = widget.snapshot?.hand?.currentBet == 0;
      return Row(
        children: [
          Expanded(
            child: _ActionButton(
              key: const Key('action-fold'),
              label: l10n.fold,
              hint: shortcutLabel(ShortcutAction.fold),
              pad: padLabel(ShortcutAction.fold),
              enabled: false,
              onPressed: () {},
            ),
          ),
          const Gap(6),
          Expanded(
            child: _ActionButton(
              key: const Key('action-check-call'),
              label: l10n.check,
              hint: shortcutLabel(ShortcutAction.checkCall),
              pad: padLabel(ShortcutAction.checkCall),
              enabled: false,
              onPressed: () {},
            ),
          ),
          const Gap(6),
          Expanded(
            child: _ActionButton(
              key: const Key('action-raise'),
              label: opening ? l10n.bet : l10n.raise,
              hint: shortcutLabel(ShortcutAction.openRaise),
              pad: padLabel(ShortcutAction.openRaise),
              enabled: false,
              onPressed: () {},
            ),
          ),
        ],
      );
    }
    final raiseLabel = m.isOpeningBet ? l10n.bet : l10n.raise;
    final compact = isCompactActionBar(context);
    final rows = <Widget>[];
    if (_raiseOpen && m.canRaise) {
      rows.add(
        _RaisePanel(
          model: m,
          amount: _amount,
          controller: _amountController,
          focusNode: _amountFocus,
          notice: _notice,
          fmt: _fmt,
          bbMode: _bbMode,
          onAmount: (v) => _setAmount(v, notice: true),
          onInput: (text) {
            // The field reports our own changes (presets, clamping) too;
            // only typed text is news, and it is judged by the range of
            // the turn it arrives in.
            final m = _model;
            if (m == null || !m.canRaise || text == _inputText(_amount)) {
              return;
            }
            final v = _bbMode
                ? parseBigBlinds(text, m.bigBlind)
                : int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
            if (v != null) {
              final clamped = m.clamp(v);
              setState(() {
                _amount = clamped;
                _notice = clamped != v
                    ? l10n.amountRange(_fmt(m.raise!.min), _fmt(m.raise!.max))
                    : null;
              });
            }
          },
          onPreset: preset,
          onConfirm: confirm,
          onCancel: cancel,
        ),
      );
      rows.add(const Gap(8));
    }
    // The slots stay put on a wide bar. A phone hands the width to the two
    // amounts while raising: "Mitgehen 1.200" and "Erhöhen auf 10.000".
    final slots = _raiseOpen && compact ? (4, 6, 7) : (1, 1, 1);
    final callLabel = m.canCall ? l10n.call(_fmt(m.callAmount)) : l10n.check;
    rows.add(
      Row(
        children: [
          Expanded(
            flex: slots.$1,
            child: _ActionButton(
              key: const Key('action-fold'),
              label: l10n.fold,
              hint: shortcutLabel(ShortcutAction.fold),
              pad: padLabel(ShortcutAction.fold),
              enabled: m.canFold && armed,
              onPressed: fold,
            ),
          ),
          const Gap(6),
          Expanded(
            flex: slots.$2,
            child: _ActionButton(
              key: const Key('action-check-call'),
              label: callLabel,
              hint: shortcutLabel(ShortcutAction.checkCall),
              pad: padLabel(ShortcutAction.checkCall),
              enabled: (m.canCheck || m.canCall) && armed,
              onPressed: checkOrCall,
            ),
          ),
          const Gap(6),
          Expanded(
            flex: slots.$3,
            child: _ActionButton(
              // A stack too short to bet or raise has nothing to choose:
              // the button is the all-in itself and acts on the press.
              key: const Key('action-raise'),
              label: !_raiseOpen
                  ? (m.canShoveOnly
                        ? l10n.allInAmount(_fmt(m.allIn))
                        : raiseLabel)
                  : m.isOpeningBet
                  ? l10n.betAmount(_fmt(_amount))
                  : l10n.raiseTo(_fmt(_amount)),
              hint: shortcutLabel(
                _raiseOpen ? ShortcutAction.confirm : ShortcutAction.openRaise,
              ),
              pad: padLabel(
                _raiseOpen ? ShortcutAction.confirm : ShortcutAction.openRaise,
              ),
              enabled: (m.canRaise || m.canShoveOnly) && armed,
              confirming: _raiseOpen,
              onPressed: () => _raiseOpen ? confirm() : openRaise(),
            ),
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  /// The run-it-twice vote (or its outcome) while it is pending; null
  /// otherwise.
  Widget? _resultRow(BuildContext context, You you) {
    final l10n = context.l10n;
    final snap = widget.snapshot!;
    final items = <Widget>[];
    if ((you.canRunTwice ?? false) && widget.callbacks.runTwice != null) {
      items.add(Text(l10n.runTwiceQuestion).semiBold().small());
      items.add(
        PrimaryButton(
          key: const Key('run-twice-yes'),
          size: ButtonSize.small,
          onPressed: () => widget.callbacks.runTwice!(true),
          child: Text(l10n.runTwiceYes),
        ),
      );
      items.add(
        OutlineButton(
          key: const Key('run-twice-no'),
          size: ButtonSize.small,
          onPressed: () => widget.callbacks.runTwice!(false),
          child: Text(l10n.runTwiceNo),
        ),
      );
    } else if (you.runTwiceVote != null &&
        (snap.hand?.runTwiceEndsTs ?? 0) > 0) {
      items.add(
        Text(
          you.runTwiceVote! ? l10n.runTwiceWaiting : l10n.runTwiceDeclined,
          key: const Key('run-twice-status'),
        ).muted().small(),
      );
    }
    if (items.isEmpty) return null;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }

  /// Show first / second / both cards and rabbit hunt as equal-width,
  /// full-size buttons in place of the action buttons once the hand is
  /// over for the viewer; null while none is on offer.
  Widget? _resultButtons(BuildContext context, You you) {
    final l10n = context.l10n;
    final items = <Widget>[];
    final compact = isCompactActionBar(context);
    Widget label(String text) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: compact ? const TextStyle(fontSize: compactActionLabelSize) : null,
    );
    // An icon in front of a label belongs in the same centred row as the
    // label. A button's `leading` slot sits outside the aligned child, so a
    // button wide enough to fill the bar leaves the icon pinned to its left
    // edge with the words adrift in the middle of what is left.
    Widget withIcon(IconData icon, Widget child) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const Gap(8),
        Flexible(child: child),
      ],
    );
    if (you.canShowCards) {
      final first = widget.shown.isNotEmpty && widget.shown[0];
      final second = widget.shown.length > 1 && widget.shown[1];
      // On narrow screens the three buttons say it with the cards alone:
      // the white card (with its little ace) is the one that gets shown.
      Widget cards(
        String text,
        ShortcutAction action, {
        required bool a,
        required bool b,
      }) => compact
          ? Semantics(
              label: text,
              button: true,
              child: ShownCardsIcon(first: a, second: b),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: label(text)),
                KbdHint(shortcutLabel(action), leadingGap: 6),
              ],
            );
      items.add(
        OutlineButton(
          key: const Key('show-first'),
          size: actionButtonSize,
          alignment: Alignment.center,
          onPressed: first ? null : () => widget.callbacks.showCards('first'),
          child: cards(
            l10n.showFirstCard,
            ShortcutAction.showFirst,
            a: true,
            b: false,
          ),
        ),
      );
      items.add(
        OutlineButton(
          key: const Key('show-second'),
          size: actionButtonSize,
          alignment: Alignment.center,
          onPressed: second ? null : () => widget.callbacks.showCards('second'),
          child: cards(
            l10n.showSecondCard,
            ShortcutAction.showSecond,
            a: false,
            b: true,
          ),
        ),
      );
      items.add(
        SecondaryButton(
          key: const Key('show-both'),
          size: actionButtonSize,
          alignment: Alignment.center,
          onPressed: () => widget.callbacks.showCards('both'),
          child: switch (cards(
            l10n.showCards,
            ShortcutAction.showBoth,
            a: true,
            b: true,
          )) {
            final child when compact => child,
            final child => withIcon(LucideIcons.eye, child),
          },
        ),
      );
    }
    if (you.canRabbitHunt && widget.callbacks.rabbitHunt != null) {
      items.add(
        SecondaryButton(
          key: const Key('rabbit-hunt'),
          size: actionButtonSize,
          alignment: Alignment.center,
          onPressed: widget.callbacks.rabbitHunt,
          child: withIcon(
            LucideIcons.rabbit,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: label(l10n.rabbitHunt)),
                KbdHint(
                  shortcutLabel(ShortcutAction.rabbitHunt),
                  leadingGap: 6,
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (items.isEmpty) return null;
    return Row(
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const Gap(6),
          Expanded(child: item),
        ],
      ],
    );
  }
}

/// The size of the bottom row (action buttons, show-cards buttons, the
/// folded notice): one and a half times the small buttons above it.
const ButtonSize actionButtonSize = ButtonSize(1.125);

/// Below this width the bottom row is a phone: smaller labels, and no
/// keyboard hints since there is no keyboard.
const double compactActionBarWidth = 600;

/// Whether the bar is on a phone-sized screen.
bool isCompactActionBar(BuildContext context) =>
    MediaQuery.sizeOf(context).width < compactActionBarWidth;

/// The label size of the bottom row on a phone.
const double compactActionLabelSize = 12;

/// The colour code of the action buttons.
/// The line the house strategy would take, with the numbers behind it and
/// a bar that compares them without arithmetic: the filled part is how
/// often the hand wins, the mark is how often it has to. Left of the mark
/// the call loses money, right of it it makes money.
/// Everything the help has to say, in one box: the hand being held, what
/// the board makes of it, and — on the player's own turn — the line the
/// house strategy would take. It is the only place any of it appears, so a
/// player learns where to look once.
///
/// The sections are told apart by more than line breaks: the hand wears a
/// card, each note the icon and colour of what it is (amber for what the
/// board owes the others, teal for what is still coming, gold for a hand
/// nothing beats), and the suggestion sits behind a rule in the colour of
/// the action it names.
class _HelpBox extends StatelessWidget {
  const _HelpBox({
    required this.fmt,
    this.strength,
    this.notes = const [],
    this.showOdds = false,
    this.onRankings,
    this.onExplain,
    this.handLine,
  });

  final String Function(int) fmt;

  /// The server's reading of this turn, when there is one. Null off turn,
  /// where the box still has the hand and the board to show.
  final Strength? strength;
  final List<HandNote> notes;
  final bool showOdds;
  final VoidCallback? onRankings;
  final VoidCallback? onExplain;

  /// The hand being held, already written in the player's language.
  final String? handLine;

  static bool hasContent({
    required String? handLine,
    required List<HandNote> notes,
    required Strength? strength,
  }) =>
      (handLine != null && handLine.isNotEmpty) ||
      notes.isNotEmpty ||
      strength?.advice != null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final advice = strength?.advice;
    final hand = handLine;
    return Container(
      key: const Key('advice-box'),
      padding: const EdgeInsets.fromLTRB(10, 7, 6, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.muted.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.border),
      ),
      // No size animation here: the box has to be able to grow upwards as
      // a street adds a note, and an animated box clips whatever has not
      // been measured yet — which is the top of itself.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // The hand, first and named as the player's own.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  LucideIcons.spade,
                  size: 13,
                  color: theme.colorScheme.mutedForeground,
                ),
              ),
              const Gap(6),
              Expanded(
                child: hand == null || hand.isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        l10n.yourHand(hand),
                        key: const Key('box-hand'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              if (onRankings != null)
                GhostButton(
                  key: const Key('advice-rankings'),
                  density: ButtonDensity.compact,
                  onPressed: onRankings,
                  child: Icon(
                    LucideIcons.listOrdered,
                    size: 13,
                    color: theme.colorScheme.mutedForeground,
                  ),
                ),
              if (advice != null && onExplain != null)
                GhostButton(
                  key: const Key('advice-explain'),
                  density: ButtonDensity.compact,
                  onPressed: onExplain,
                  child: Icon(
                    LucideIcons.circleHelp,
                    size: 13,
                    color: theme.colorScheme.mutedForeground,
                  ),
                ),
            ],
          ),
          if (notes.isNotEmpty) ...[const Gap(5), BoardNotes(notes: notes)],
          if (advice != null) ...[
            const Gap(7),
            _AdviceSection(
              strength: strength!,
              advice: advice,
              fmt: fmt,
              showOdds: showOdds,
            ),
          ],
        ],
      ),
    );
  }
}

/// The suggestion half of the box: a rule in the colour of the action, the
/// line itself, and the reason under it.
class _AdviceSection extends StatelessWidget {
  const _AdviceSection({
    required this.strength,
    required this.advice,
    required this.fmt,
    required this.showOdds,
  });

  final Strength strength;
  final Advice advice;
  final String Function(int) fmt;
  final bool showOdds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final equity = strength.equity.clamp(0.0, 1.0);
    final need = advice.need.clamp(0.0, 1.0);
    final verdict = switch (advice.action) {
      'call' => l10n.adviceWorthCall,
      'raise' when advice.sizing == 'small' => l10n.adviceRaiseLittle(
        fmt(advice.amount),
      ),
      'raise' => l10n.adviceRaiseLot(fmt(advice.amount)),
      'all_in' => l10n.adviceWorthAllIn,
      'check' => l10n.adviceCheck,
      _ => l10n.adviceFold,
    };
    final why = switch (advice.reason) {
      'strong_start' => l10n.whyStrongStart,
      'weak_start' => l10n.whyWeakStart,
      'cheap_look' => l10n.whyCheapLook,
      'free_look' => l10n.whyFreeLook,
      'worth_price' => l10n.whyWorthPrice,
      'too_expensive' => l10n.whyTooExpensive,
      'nothing_there' => l10n.whyNothingThere,
      'ahead' => l10n.whyAhead,
      'nothing_to_bet' => l10n.whyNothingToBet,
      _ => '',
    };
    // One colour for the section, taken from the line itself: reading it
    // off the equity would put a red bar under a green "raise a lot".
    final colour = switch (advice.action) {
      'fold' => theme.colorScheme.destructive,
      'check' => theme.colorScheme.mutedForeground,
      _ => theme.colorScheme.primary,
    };
    // The price is only the question when the choice is to pay it or not.
    final weighing =
        need > 0 && (advice.action == 'call' || advice.action == 'fold');
    final percent = (equity * 100).round();
    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colour, width: 2)),
      ),
      padding: const EdgeInsets.only(left: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(LucideIcons.scale, size: 11, color: colour),
              const Gap(5),
              Text(
                l10n.adviceHint.toUpperCase(),
                key: const Key('advice-hint-label'),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: colour,
                ),
              ),
            ],
          ),
          const Gap(1),
          // The line changes as the betting does; fading it keeps a new
          // verdict from reading as the old one at a glance.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            // The switcher needs a key that changes with the line; the
            // line itself keeps a stable one so it can still be found.
            child: KeyedSubtree(
              key: ValueKey('$verdict|${advice.reason}'),
              child: Text(
                verdict,
                key: const Key('advice-verdict'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colour,
                ),
              ),
            ),
          ),
          if (why.isNotEmpty && advice.action != 'check')
            Text(
              why,
              key: const Key('advice-why'),
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.mutedForeground,
              ),
            ),
          if (showOdds) ...[
            const Gap(5),
            _ChanceBar(
              equity: equity,
              need: weighing ? need : 0,
              colour: colour,
            ),
            const Gap(3),
            Text(
              weighing
                  ? l10n.adviceChanceAndPrice(
                      '$percent',
                      '${(need * 100).round()}',
                    )
                  : l10n.adviceChance('$percent'),
              key: const Key('advice-numbers'),
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.mutedForeground,
              ),
            ),
            if (advice.action == 'fold' && need > 0 && equity >= need)
              Text(
                l10n.adviceCloseButRandom,
                key: const Key('advice-close'),
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.mutedForeground,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// What the box is and is not, for whoever taps the question mark. The
/// heading already says "suggestion"; this is the rest of the truth — that
/// it is the bots' own brain, that it guesses against random hands, and
/// that it will never tell anybody to bluff.
Future<void> showAdviceExplainer(BuildContext context) => showOverlay<void>(
  context,
  const DialogConfiguration(),
  builder: (context) => AlertDialog(
    title: Text(context.l10n.adviceExplainTitle),
    content: SizedBox(
      width: math.min(420.0, MediaQuery.sizeOf(context).width - 40),
      child: Text(context.l10n.adviceExplainBody).small(),
    ),
    actions: [
      PrimaryButton(
        key: const Key('advice-explain-close'),
        onPressed: () => closeOverlay<void>(context),
        child: Text(context.l10n.close),
      ),
    ],
  ),
).future;

/// How often the hand wins against how often it has to: a filled bar and a
/// mark on it. The comparison is the message, so it is drawn rather than
/// left to the reader.
class _ChanceBar extends StatelessWidget {
  const _ChanceBar({
    required this.equity,
    required this.need,
    required this.colour,
  });

  final double equity;
  final double need;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return SizedBox(
          height: 8,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.muted,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: w * equity,
                decoration: BoxDecoration(
                  color: colour.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (need > 0)
                Positioned(
                  left: (w * need).clamp(0.0, w - 2),
                  child: Container(
                    key: const Key('advice-need-mark'),
                    width: 2,
                    height: 8,
                    color: theme.colorScheme.foreground,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// An action button that fills its slot. Fold, call and raise look alike, so
/// the bar does not favour a choice; only the button that sends the amount
/// just picked is [confirming] and filled.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.label,
    required this.hint,
    this.pad,
    required this.enabled,
    required this.onPressed,
    this.confirming = false,
  });

  final String label;
  final String hint;
  final String? pad;
  final bool enabled;
  final VoidCallback onPressed;
  final bool confirming;

  @override
  Widget build(BuildContext context) {
    final style = confirming
        ? const ButtonStyle.primary(size: actionButtonSize)
        : const ButtonStyle.secondary(size: actionButtonSize);
    return Button(
      style: isCompactActionBar(context)
          ? style.copyWith(
              textStyle: (context, states, value) =>
                  value.copyWith(fontSize: compactActionLabelSize),
              // The call amount must never be cut off.
              padding: (context, states, value) => value
                  .resolve(Directionality.of(context))
                  .copyWith(left: 8, right: 8),
            )
          : style,
      onPressed: enabled ? onPressed : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          KbdHint(hint, pad: pad, leadingGap: 6),
        ],
      ),
    );
  }
}

/// Picks the amount of a bet or raise: field, slider, ± one big blind and
/// the presets. One line where there is room; on a narrow bar the presets
/// take a row of their own, equally wide so that none is easy to mispress.
class _RaisePanel extends StatelessWidget {
  const _RaisePanel({
    required this.model,
    required this.amount,
    required this.controller,
    required this.focusNode,
    required this.notice,
    required this.fmt,
    required this.bbMode,
    required this.onAmount,
    required this.onInput,
    required this.onPreset,
    required this.onConfirm,
    required this.onCancel,
  });

  final ActionBarModel model;
  final int amount;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? notice;
  final String Function(int) fmt;
  final bool bbMode;
  final ValueChanged<int> onAmount;
  final ValueChanged<String> onInput;
  final ValueChanged<int> onPreset;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// From this width on everything fits on one line.
  static const _oneLineWidth = 1040.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = model.raise!;
    return Container(
      key: const Key('raise-control'),
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.colorScheme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = isCompactActionBar(context);
              if (constraints.maxWidth >= _oneLineWidth) {
                return Row(
                  spacing: 6,
                  children: [
                    ..._amount(context, label: true),
                    ..._presets(context),
                    _cancel(context),
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      for (final p in _presets(context)) Expanded(child: p),
                    ],
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      ..._amount(context, label: !compact),
                      if (!compact) _cancel(context),
                    ],
                  ),
                ],
              );
            },
          ),
          const Gap(4),
          Row(
            children: [
              Expanded(
                child: Text(
                  notice ?? context.l10n.amountRange(fmt(r.min), fmt(r.max)),
                  key: const Key('raise-notice'),
                  style: TextStyle(
                    fontSize: 12,
                    color: notice != null
                        ? AppColors.of(context).warning
                        : theme.colorScheme.mutedForeground,
                  ),
                ),
              ),
              // On a phone the amount row has no room for it.
              if (isCompactActionBar(context)) _cancel(context),
            ],
          ),
        ],
      ),
    );
  }

  /// The amount as a number and on the slider, big blind steps either side.
  List<Widget> _amount(BuildContext context, {required bool label}) {
    final l10n = context.l10n;
    final r = model.raise!;
    final bb = model.bigBlind;
    final range = (r.max - r.min).toDouble();
    final position = range <= 0
        ? 0.0
        : ((amount - r.min) / range).clamp(0.0, 1.0);
    return [
      if (label)
        Text(model.isOpeningBet ? l10n.bet : l10n.raiseToLabel).small(),
      SizedBox(
        width: 96,
        child: TextField(
          key: const Key('raise-amount'),
          controller: controller,
          focusNode: focusNode,
          style: const TextStyle(fontFamily: monoFont),
          textAlign: TextAlign.right,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            if (bbMode)
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            else
              FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: onInput,
          onSubmitted: (_) => onConfirm(),
        ),
      ),
      if (bbMode) const Text('BB').muted().small(),
      OutlineButton(
        key: const Key('amount-down'),
        size: ButtonSize.small,
        density: ButtonDensity.icon,
        onPressed: bb > 0 ? () => onAmount(amount - bb) : null,
        child: const Icon(LucideIcons.minus, size: 14),
      ),
      Expanded(
        child: Slider(
          value: SliderValue.single(position),
          onChanged: range <= 0
              ? null
              : (v) {
                  final raw = r.min + (v.value * range).round();
                  final stepped = bb > 0 ? (raw ~/ bb) * bb : raw;
                  onAmount(stepped < r.min ? r.min : stepped);
                },
        ),
      ),
      OutlineButton(
        key: const Key('amount-up'),
        size: ButtonSize.small,
        density: ButtonDensity.icon,
        onPressed: bb > 0 ? () => onAmount(amount + bb) : null,
        child: const Icon(LucideIcons.plus, size: 14),
      ),
    ];
  }

  List<Widget> _presets(BuildContext context) {
    final l10n = context.l10n;
    final presets = <(String, int?, ShortcutAction)>[
      (l10n.presetMin, 0, ShortcutAction.preset1),
      (l10n.presetHalfPot, 1, ShortcutAction.preset2),
      (l10n.presetThreeQuarterPot, 2, ShortcutAction.preset3),
      (l10n.presetPot, 3, ShortcutAction.preset4),
      (l10n.presetAllIn, null, ShortcutAction.selectAllIn),
    ];
    return [
      for (final (label, index, action) in presets)
        OutlineButton(
          key: index == null
              ? const Key('action-all-in')
              : Key('preset-$index'),
          size: ButtonSize.small,
          onPressed: () =>
              index == null ? onAmount(model.raise!.max) : onPreset(index),
          child: _hinted(
            label,
            action,
            pad: index == null ? padLabel(action) : null,
          ),
        ),
    ];
  }

  Widget _cancel(BuildContext context) => GhostButton(
    key: const Key('raise-cancel'),
    size: ButtonSize.small,
    onPressed: onCancel,
    child: _hinted(
      context.l10n.cancel,
      ShortcutAction.cancel,
      pad: padLabel(ShortcutAction.cancel),
    ),
  );

  Widget _hinted(String label, ShortcutAction action, {String? pad}) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      KbdHint(shortcutLabel(action), pad: pad, leadingGap: 4),
    ],
  );
}

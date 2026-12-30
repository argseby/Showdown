import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/l10n.dart';
import '../../../app/preferences.dart';
import '../../../app/theme.dart';
import '../../../core/formatting.dart';
import '../../../protocol/protocol.dart';
import '../../../shared/chip_stack.dart';
import '../../../shared/chips.dart';

enum SeatRole { dealer, smallBlind, bigBlind }

/// The dealer button and the blind markers. The button is the solid one, as
/// on a real table; the blinds are outlined.
class RoleMarker extends StatelessWidget {
  const RoleMarker({super.key, required this.role, this.size = 20});

  final SeatRole role;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final dealer = role == SeatRole.dealer;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dealer ? scheme.foreground : scheme.background,
        border: Border.all(
          color: dealer ? scheme.foreground : scheme.mutedForeground,
        ),
      ),
      child: Text(
        switch (role) {
          SeatRole.dealer => l10n.badgeDealer,
          SeatRole.smallBlind => l10n.badgeSmallBlind,
          SeatRole.bigBlind => l10n.badgeBigBlind,
        },
        style: TextStyle(
          fontFamily: monoFont,
          fontSize: size * (dealer ? 0.55 : 0.45),
          fontWeight: FontWeight.w600,
          color: dealer ? scheme.background : scheme.foreground,
          height: 1,
        ),
      ),
    );
  }
}

/// The text of a seat's last action ("Check", "Raise to 300").
String actionLabel(
  AppLocalizations l10n,
  LastAction a, {
  required ChipDisplay chipDisplay,
  required int bigBlind,
  required String locale,
}) {
  final amount = formatAmount(
    a.amount,
    mode: chipDisplay,
    bigBlind: bigBlind,
    locale: locale,
  );
  return switch (a.kind) {
    'fold' => l10n.fold,
    'check' => l10n.check,
    'call' => l10n.call(amount),
    'bet' => l10n.betAmount(amount),
    'raise' => l10n.raiseTo(amount),
    _ => a.kind,
  };
}

/// What a seat has in front of it, in one pill: its marker, its last action
/// and the chips it bet on this street.
///
/// A new action is written out for a few seconds. After that a bet or raise
/// stays as it is, a call turns into the chips in front of the seat, a check
/// or fold turns quiet, and whatever belongs to an earlier street goes.
class SeatPill extends StatefulWidget {
  const SeatPill({
    super.key,
    required this.seat,
    required this.action,
    required this.bet,
    required this.street,
    required this.bigBlind,
    required this.chipDisplay,
    required this.stacks,
    required this.compact,
    this.role,
  });

  final int seat;

  /// Drawn inside the pill; null where the marker sits on the avatar.
  final SeatRole? role;
  final LastAction? action;

  /// Chips bet on this street, still in front of the seat.
  final int bet;
  final String? street;
  final int bigBlind;
  final ChipDisplay chipDisplay;

  /// Chip stacks, or the plain chip icon.
  final bool stacks;
  final bool compact;

  @override
  State<SeatPill> createState() => _SeatPillState();
}

class _SeatPillState extends State<SeatPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fresh = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// The street the action was made on is over.
  bool _past = false;

  /// The action put chips in front, and they have gone to the pot since.
  bool get _collected =>
      widget.bet == 0 &&
      const {'call', 'bet', 'raise'}.contains(widget.action?.kind);

  @override
  void initState() {
    super.initState();
    _fresh.addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() {});
    });
    // Joining mid-hand: what was said on an earlier street is old news.
    if (_collected) {
      _fresh.value = 1;
    } else if (widget.action != null) {
      _fresh.forward();
    }
  }

  @override
  void didUpdateWidget(covariant SeatPill old) {
    super.didUpdateWidget(old);
    final nextStreet = old.street != widget.street;
    if (widget.action != old.action) {
      // The action that closes a street arrives together with the next one.
      _past = nextStreet;
      if (widget.action == null) {
        _fresh.reset();
      } else {
        _fresh.forward(from: 0);
      }
    } else if (nextStreet) {
      _past = true;
    }
  }

  @override
  void dispose() {
    _fresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final compact = widget.compact;
    final fontSize = compact ? 11.0 : 12.0;
    final action = widget.action;
    final fresh = !_fresh.isCompleted;
    final mono = TextStyle(fontFamily: monoFont, fontSize: fontSize);

    String amount(int v) => formatAmount(
      v,
      mode: widget.chipDisplay,
      bigBlind: widget.bigBlind,
      locale: locale,
    );

    InlineSpan? text;
    if (action != null &&
        (fresh ||
            action.kind == 'fold' ||
            (!_past && !_collected && action.kind != 'call'))) {
      final label = actionLabel(
        l10n,
        action,
        chipDisplay: widget.chipDisplay,
        bigBlind: widget.bigBlind,
        locale: locale,
      );
      final number = amount(action.amount);
      final at = action.amount > 0 ? label.indexOf(number) : -1;
      final quiet = !fresh && widget.bet == 0;
      text = TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: quiet ? scheme.mutedForeground : scheme.foreground,
        ),
        children: at < 0
            ? [TextSpan(text: label)]
            : [
                TextSpan(text: label.substring(0, at)),
                TextSpan(text: number, style: mono),
                TextSpan(text: label.substring(at + number.length)),
              ],
      );
    } else if (widget.bet > 0) {
      text = TextSpan(
        text: amount(widget.bet),
        style: mono.copyWith(color: scheme.foreground),
      );
    }

    final role = widget.role;
    final marker = role == null
        ? null
        : RoleMarker(key: ValueKey('marker-${widget.seat}'), role: role);
    final Widget content;
    if (text == null) {
      content = marker ?? const SizedBox.shrink();
    } else {
      content = Container(
        key: ValueKey('pill-${widget.seat}'),
        padding: EdgeInsets.fromLTRB(
          marker != null ? 3 : (compact ? 7 : 10),
          compact ? 1 : 3,
          compact ? 7 : 10,
          compact ? 1 : 3,
        ),
        constraints: BoxConstraints(minHeight: compact ? 18 : 26),
        decoration: BoxDecoration(
          color: scheme.secondary,
          border: Border.all(color: scheme.input),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (marker != null) ...[marker, const Gap(6)],
            if (widget.bet > 0) ...[
              if (widget.stacks)
                ChipStackView(
                  key: ValueKey('bet-stack-${widget.seat}'),
                  amount: widget.bet,
                  bigBlind: widget.bigBlind,
                  chipWidth: compact ? 7 : 9,
                  maxChips: 8,
                )
              else
                ChipIcon(size: 12, color: chipAmountColor(widget.bet)),
              Gap(compact ? 4 : 6),
            ],
            Text.rich(text, maxLines: 1, softWrap: false),
          ],
        ),
      );
    }
    // Fades out when the street ends and the chips move to the pot.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: KeyedSubtree(key: ValueKey((text != null, role)), child: content),
    );
  }
}

/// Puts every seat's pill on the felt, straight in front of its seat; the
/// child ids are the seat numbers. On a flat felt neighbours would meet at
/// its ends, so a pill moves to the nearest free spot.
class PillsLayout extends MultiChildLayoutDelegate {
  PillsLayout({
    required this.felt,
    required this.seats,
    required this.occupied,
    required this.keepOut,
  });

  final Rect felt;

  /// Centre of every seat box.
  final Map<int, Offset> seats;

  /// Where the seats' own content is.
  final List<Rect> occupied;

  /// The board and the pots.
  final Rect keepOut;

  @override
  void performLayout(Size size) {
    final placed = <Rect>[];
    for (final MapEntry(key: seat, value: center) in seats.entries) {
      if (!hasChild(seat)) continue;
      final pill = layoutChild(seat, BoxConstraints.loose(size));
      final rect = pill.isEmpty
          ? Rect.fromCenter(center: center, width: 0, height: 0)
          : freeSpot(
              Rect.fromCenter(
                center: pillCenter(felt, center, pill, keepOut),
                width: pill.width,
                height: pill.height,
              ),
              [...placed.map((r) => r.inflate(3)), keepOut, ...occupied],
              felt.center,
            );
      if (!pill.isEmpty) placed.add(rect);
      positionChild(seat, rect.topLeft);
    }
  }

  @override
  bool shouldRelayout(PillsLayout old) => true;
}

/// [rect], or the nearest place for it that overlaps nothing in [taken]:
/// up, down, or in towards [middle].
Rect freeSpot(Rect rect, List<Rect> taken, Offset middle) {
  bool free(Rect r) => !taken.any(r.overlaps);
  if (free(rect)) return rect;
  final inward = (middle.dx - rect.center.dx).sign;
  Rect? best;
  var bestDistance = double.infinity;
  for (var dx = 0.0; dx <= 160; dx += 4) {
    for (var dy = -40.0; dy <= 40; dy += 2) {
      final distance = Offset(dx, dy).distance;
      if (distance >= bestDistance) continue;
      final moved = rect.shift(Offset(dx * inward, dy));
      if (free(moved)) {
        best = moved;
        bestDistance = distance;
      }
    }
  }
  return best ?? rect;
}

/// The centre of a pill of [size] for the seat centred at [seat].
Offset pillCenter(Rect felt, Offset seat, Size size, Rect keepOut) {
  final c = felt.center;
  final h = felt.height / 2;
  final half = math.max(0.0, felt.width / 2 - h);
  // The felt is a stadium: its nearest edge point lies on the ray from the
  // nearest point of its centre line to the seat.
  final anchor = Offset((seat.dx - c.dx).clamp(-half, half) + c.dx, c.dy);
  final toSeat = seat - anchor;
  final dist = toSeat.distance;
  if (dist == 0) return anchor;
  final dir = toSeat / dist;
  final inset =
      dir.dx.abs() * size.width / 2 + dir.dy.abs() * size.height / 2 + 4;
  var center = anchor + dir * math.max(0.0, math.min(h, dist) - inset);
  for (var i = 0; i < 24; i++) {
    final pill = Rect.fromCenter(
      center: center,
      width: size.width,
      height: size.height,
    );
    if (!pill.overlaps(keepOut)) break;
    center += dir * 2;
  }
  return center;
}

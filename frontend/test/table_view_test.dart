import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/app/preferences.dart';
import 'package:showdown/core/peer_prefs.dart';
import 'package:showdown/core/ws_client.dart';
import 'package:showdown/features/table/table_session.dart';
import 'package:showdown/features/table/widgets/seat_pill.dart';
import 'package:showdown/features/table/widgets/seat_widget.dart';
import 'package:showdown/features/table/widgets/table_view.dart';
import 'package:showdown/protocol/protocol.dart';
import 'package:showdown/shared/playing_card.dart';
import 'package:showdown/shared/pot_colors.dart';

import 'test_helpers.dart';

/// Puts the hand line on the felt; below the table is the default.
class _BoardHandLine extends HandLineNotifier {
  @override
  HandLinePlacement build() => HandLinePlacement.board;
}

final _onBoard = [handLineProvider.overrideWith(_BoardHandLine.new)];

/// Numbers only, no chip stacks.
class _NoStacks extends ChipStacksNotifier {
  @override
  bool build() => false;
}

/// Other players' hats hidden.
class _NoHats extends ShowHatsNotifier {
  @override
  bool build() => false;
}

/// Win streaks hidden.
class _NoHeat extends ShowHeatNotifier {
  @override
  bool build() => false;
}

/// The viewer rotated to the bottom instead of fixed seats.
class _Rotating extends FixedSeatsNotifier {
  @override
  bool build() => false;
}

/// The viewer's own five ringed — the help a player gets by asking for it,
/// which is off until they do.
class _Highlighting extends HandHighlightNotifier {
  @override
  bool build() => true;
}

void main() {
  test('seat positions rotate the viewer to the bottom', () {
    expect(TableView.positionOf(4, 4, 9), 0);
    expect(TableView.positionOf(5, 4, 9), 1);
    expect(TableView.positionOf(3, 4, 9), 8);
    const oval = Rect.fromLTWH(0, 0, 400, 200);
    final bottom = TableView.seatPoint(0, 9, oval);
    expect(bottom.dx, closeTo(200, 0.01));
    expect(bottom.dy, closeTo(200, 0.01));
  });

  testWidgets('fixed seats keep seat 0 at the bottom for a viewer at seat 4', (
    tester,
  ) async {
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: fixtureSnapshot(),
      identity: const YouIdentity(role: 'player', playerId: 'p4', seat: 4),
    );
    Widget view() => SizedBox(
      width: 1000,
      height: 600,
      child: TableView(
        session: session,
        onTakeSeat: (_) {},
        onSelfTap: () {},
        onPlayerTap: (_) {},
      ),
    );
    // Default: fixed. Seat 0 is the lowest seat, every empty seat shows.
    await tester.pumpWidget(wrap(view()));
    await tester.pump();
    final seat0 = tester.getCenter(find.byKey(const Key('player-seat-0')));
    final seat4 = tester.getCenter(find.byKey(const Key('player-seat-4')));
    expect(seat0.dy, greaterThan(seat4.dy));
    final taken = fixtureSnapshot().seats.where((s) => s.player != null);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('take-seat-'),
      ),
      findsNWidgets(fixtureSnapshot().seats.length - taken.length),
    );
    // Rotating: the viewer's seat 4 is the lowest, one free seat shows.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      wrap(view(), overrides: [fixedSeatsProvider.overrideWith(_Rotating.new)]),
    );
    await tester.pump();
    final r0 = tester.getCenter(find.byKey(const Key('player-seat-0')));
    final r4 = tester.getCenter(find.byKey(const Key('player-seat-4')));
    expect(r4.dy, greaterThan(r0.dy));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('take-seat-'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('hats and the fire ring follow the snapshot and the setting', (
    tester,
  ) async {
    // Alice (the viewer) wears a crown; Bob wears a cowboy hat and runs hot.
    final snap = fixtureSnapshot().copyWith(
      seats: [
        for (final sv in fixtureSnapshot().seats)
          sv.seat == 0
              ? sv.copyWith(player: sv.player?.copyWith(hat: 'crown'))
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    Widget view() =>
        SizedBox(width: 1000, height: 600, child: TableView(session: session));
    await tester.pumpWidget(wrap(view()));
    await tester.pump();
    expect(find.byKey(const ValueKey('hat-worn-crown')), findsOneWidget);
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsOneWidget);
    expect(find.byKey(const Key('heat-4')), findsOneWidget);
    expect(find.byKey(const Key('heat-0')), findsNothing);
    // With the setting off only the own hat stays (a fresh scope: a live
    // ProviderScope may not change its number of overrides).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      wrap(view(), overrides: [showHatsProvider.overrideWith(_NoHats.new)]),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('hat-worn-crown')), findsOneWidget);
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsNothing);
    expect(find.byKey(const Key('heat-4')), findsOneWidget);
    // Win streaks off: no fire ring on any seat, hats unaffected.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      wrap(view(), overrides: [showHeatProvider.overrideWith(_NoHeat.new)]),
    );
    await tester.pump();
    expect(find.byKey(const Key('heat-4')), findsNothing);
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsOneWidget);
  });

  testWidgets('a seat played by a program is marked as one', (tester) async {
    // Bob (seat 4) joined as a bot; Alice (seat 0) did not.
    final snap = fixtureSnapshot().copyWith(
      seats: [
        for (final sv in fixtureSnapshot().seats)
          sv.seat == 4
              ? sv.copyWith(player: sv.player?.copyWith(bot: true))
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('bot-4')), findsOneWidget);
    expect(find.byKey(const Key('bot-0')), findsNothing);
  });

  testWidgets('a failed voice link shows a badge on that seat', (tester) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(session: session, voiceFailed: const {'p4'}),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('no-audio-4')), findsOneWidget);
    expect(find.text('No audio'), findsOneWidget);
  });

  testWidgets('renders own cards face up and omitted hole cards face down', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();

    final cards = tester
        .widgetList<PlayingCardWidget>(find.byType(PlayingCardWidget))
        .toList();
    // Alice: 2 face-up hole cards; Bob (hole_cards omitted): 2 face-down; board: 3.
    final faceUp = cards
        .where((c) => c.card != null)
        .map((c) => c.card!)
        .toList();
    final faceDown = cards.where((c) => c.card == null).length;
    expect(faceUp, containsAll(['As', 'Kd', 'Ah', '7c', '2d']));
    expect(faceUp.length, 5);
    expect(faceDown, 2);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Main pot: '), findsOneWidget);
    expect(
      find.text('Empty'),
      findsOneWidget,
    ); // the fixture lists seats 0, 1 and 4 only
    expect(find.bySemanticsLabel('face-down card'), findsNWidgets(2));
  });

  testWidgets('spectator sees every hand face down', (tester) async {
    final snap = fixtureSnapshot();
    final stripped = snap.copyWith(
      seats: [
        for (final sv in snap.seats)
          sv.copyWith(player: sv.player?.copyWith(holeCards: null)),
      ],
      you: const You(
        isAdmin: false,
        role: 'spectator',
        options: null,
        handDescription: '',
        canRebuy: false,
        canShowCards: false,
        preAction: 'none',
        canRabbitHunt: false,
      ),
    );
    final session = TableSessionState(
      snapshot: stripped,
      identity: const YouIdentity(role: 'spectator'),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('face-down card'), findsNWidgets(4));
    expect(find.bySemanticsLabel('Ace of spades'), findsNothing);
  });

  testWidgets('per-player choices hide the hat, the streak and the video', (
    tester,
  ) async {
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: fixtureSnapshot(),
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    late ProviderContainer container;
    await tester.pumpWidget(
      wrap(
        Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return SizedBox(
              width: 1000,
              height: 600,
              child: TableView(session: session),
            );
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsOneWidget);
    expect(find.byKey(const Key('heat-4')), findsOneWidget);
    container
        .read(peerPrefsProvider.notifier)
        .set(
          'p4',
          const PeerPrefs(
            muted: true,
            hideVideo: true,
            hideHat: true,
            hideHeat: true,
          ),
        );
    await tester.pump();
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsNothing);
    expect(find.byKey(const Key('heat-4')), findsNothing);
    expect(find.byKey(const Key('peer-muted-4')), findsOneWidget);
    expect(find.byKey(const Key('peer-novideo-4')), findsOneWidget);
    container
        .read(peerPrefsProvider.notifier)
        .set('p4', const PeerPrefs(volume: 0.4));
    await tester.pump();
    expect(find.byKey(const Key('peer-muted-4')), findsNothing);
    expect(find.byKey(const Key('peer-quiet-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('hat-worn-cowboy')), findsOneWidget);
  });

  testWidgets('tapping another avatar opens the player menu', (tester) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    String? tapped;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(
            session: session,
            onPlayerTap: (p) => tapped = p.name,
          ),
        ),
      ),
    );
    await tester.pump();
    // The own seat has no menu; Bob's does.
    expect(find.byKey(const Key('player-seat-0')), findsNothing);
    await tester.tap(find.byKey(const Key('player-seat-4')));
    expect(tapped, 'Bob');
  });
  _moreTests();
  _potTests();
  _handHighlightTests();
  _showdownTests();
  _markerTests();
  _phoneTests();
  _pillTests();
}

void _moreTests() {
  testWidgets('folded cards stay on the table, dimmed', (tester) async {
    final snap = fixtureSnapshot();
    final folded = snap.copyWith(
      seats: [
        for (final sv in snap.seats)
          sv.seat == 4
              ? sv.copyWith(player: sv.player?.copyWith(folded: true))
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: folded,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    // Bob's two face-down cards are still drawn, at reduced opacity.
    expect(find.bySemanticsLabel('face-down card'), findsNWidgets(2));
    final fade = tester.widget<AnimatedOpacity>(
      find.byKey(const ValueKey('hole-cards-4')),
    );
    expect(fade.opacity, foldedCardOpacity);
    expect(fade.opacity, greaterThan(0.2));
    final own = tester.widget<AnimatedOpacity>(
      find.byKey(const ValueKey('hole-cards-0')),
    );
    expect(own.opacity, 1);
  });

  testWidgets('every seat shows its last action on the felt side', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    // Bob (top of the table) bet 300; Alice (bottom, the viewer) checked;
    // a third seat is on turn so both labels are showing.
    final withActions = snap.copyWith(
      hand: snap.hand!.copyWith(toActSeat: 3),
      seats: [
        for (final sv in snap.seats)
          sv.seat == 0
              ? sv.copyWith(
                  player: sv.player?.copyWith(
                    lastAction: const LastAction(kind: 'check', amount: 0),
                  ),
                )
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: withActions,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    final table = tester.getRect(find.byType(TableView));
    final center = table.center;
    Offset seatCenter(int seat) => tester.getCenter(
      find.byWidgetPredicate((w) => w is SeatWidget && w.seat == seat),
    );
    // Alice's "Check" and Bob's "Bet 300" both sit between their seat and
    // the middle of the table, not on the far side of the seat box.
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Bet 300'), findsOneWidget);
    final check = tester.getCenter(find.text('Check'));
    final bet = tester.getCenter(find.text('Bet 300'));
    expect(
      (check - center).distance,
      lessThan((seatCenter(0) - center).distance),
    );
    expect(check.dy, lessThan(seatCenter(0).dy));
    expect(
      (bet - center).distance,
      lessThan((seatCenter(4) - center).distance),
    );
    // The label is not inside the seat box any more.
    final seatBox = tester.getRect(
      find.byWidgetPredicate((w) => w is SeatWidget && w.seat == 0),
    );
    expect(seatBox.contains(check), isFalse);
  });

  testWidgets('the spotlight follows the snapshot after later streets', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    // Bob showed a pair of queens on the flop; by the river the snapshot
    // says the board gave him a set, and that is what the table shows.
    final river = snap.copyWith(
      hand: snap.hand!.copyWith(
        street: 'river',
        board: ['Ah', '7c', '2d', 'Qh', '3s'],
        phase: 'runout',
        toActSeat: null,
      ),
      seats: [
        for (final sv in snap.seats)
          sv.seat == 4
              ? sv.copyWith(
                  player: sv.player?.copyWith(
                    holeCards: ['Qs', 'Qd'],
                    handDescription: 'Three of a Kind, Queens',
                    bestCards: ['Qs', 'Qd', 'Qh', 'Ah', '7c'],
                  ),
                )
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: river,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
      revealed: const {4},
      best: const {
        4: ['Qs', 'Qd', 'Ah', '7c', '2d'],
      },
      spotlight: const Spotlight(
        seat: 4,
        name: 'Bob',
        cards: ['Qs', 'Qd', 'Ah', '7c', '2d'],
        description: 'Pair of Queens',
      ),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    expect(find.text('Bob: Three of a Kind, Queens'), findsOneWidget);
    expect(find.text('Bob: Pair of Queens'), findsNothing);
    final highlighted = tester
        .widgetList<PlayingCardWidget>(find.byType(PlayingCardWidget))
        .where((c) => c.highlighted)
        .map((c) => c.card)
        .toSet();
    expect(highlighted, {'Qs', 'Qd', 'Qh', 'Ah', '7c'});
  });
}

void _potTests() {
  testWidgets('the hand line sits on the felt under the board', (tester) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
        overrides: _onBoard,
      ),
    );
    await tester.pump();
    final line = find.byKey(const Key('your-hand'));
    expect(line, findsOneWidget);
    expect(find.text('Your hand: Pair of Aces'), findsOneWidget);
    final table = tester.getRect(find.byType(TableView));
    final board = tester.getCenter(find.bySemanticsLabel('Ace of hearts'));
    final at = tester.getCenter(line);
    expect(at.dy, greaterThan(board.dy));
    expect((at.dx - table.center.dx).abs(), lessThan(40));
    expect(at.dy, lessThan(table.center.dy + 80));
  });

  testWidgets('pots and winner visuals wear the pot colour', (tester) async {
    final snap = fixtureSnapshot();
    final twoPots = snap.copyWith(
      hand: snap.hand!.copyWith(
        pots: const [
          PotView(amount: 300, eligibleSeats: [0, 4]),
          PotView(amount: 100, eligibleSeats: [4]),
        ],
        phase: 'showdown',
        toActSeat: null,
      ),
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: twoPots,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
      winners: const {4},
      winnerPotIndex: 1,
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    expect(find.text('Main pot: '), findsOneWidget);
    expect(find.text('Side pot 1: '), findsOneWidget);
    Color borderOf(String key) {
      final box =
          tester.widget<Container>(find.byKey(ValueKey(key))).decoration
              as BoxDecoration;
      return box.border!.top.color;
    }

    expect(borderOf('pot-0'), potGold.withValues(alpha: 0.8));
    expect(borderOf('pot-1'), potSilver.withValues(alpha: 0.8));
    // Bob won the side pot: his ring is silver, not gold.
    final bob = tester.widget<SeatWidget>(
      find.byWidgetPredicate((w) => w is SeatWidget && w.seat == 4),
    );
    expect(bob.winner, isTrue);
    expect(bob.winnerColor, potSilver);
    expect(find.byKey(const Key('winner-4')), findsOneWidget);
    expect(find.byKey(const Key('winner-0')), findsNothing);
  });
}

void _showdownTests() {
  testWidgets('a split pot highlights the cards of both winners', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    final split = snap.copyWith(
      hand: snap.hand!.copyWith(
        board: ['Ah', '7c', '2d', 'Qh', '3s'],
        phase: 'showdown',
        toActSeat: null,
      ),
      seats: [
        for (final sv in snap.seats)
          sv.seat == 4
              ? sv.copyWith(
                  player: sv.player?.copyWith(
                    holeCards: ['As', 'Kc'],
                    bestCards: ['As', 'Ah', 'Kc', 'Qh', '7c'],
                  ),
                )
              : sv.seat == 0
              ? sv.copyWith(
                  player: sv.player?.copyWith(
                    bestCards: ['As', 'Ah', 'Kd', 'Qh', '7c'],
                  ),
                )
              : sv,
      ],
    );
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: split,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
      winners: const {0, 4},
      winnerPotIndex: 0,
      winnerAmounts: const {0: 450, 4: 450},
      spotlight: const Spotlight(
        seat: 0,
        name: 'Alice & Bob',
        cards: ['As', 'Ah', 'Kd', 'Qh', '7c'],
        description: 'Pair of Aces',
        winner: true,
        potIndex: 0,
        split: true,
      ),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
        overrides: _onBoard,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final highlighted = tester
        .widgetList<PlayingCardWidget>(find.byType(PlayingCardWidget))
        .where((c) => c.highlighted)
        .map((c) => c.card)
        .toSet();
    // Both hole cards of both winners, plus the shared board cards.
    expect(highlighted, containsAll(['As', 'Kd', 'Kc', 'Ah', 'Qh', '7c']));
    expect(find.byKey(const Key('won-0')), findsOneWidget);
    expect(find.byKey(const Key('won-4')), findsOneWidget);
    expect(find.text('+450'), findsNWidgets(2));
    // The hand line stays visible next to the spotlight.
    expect(find.byKey(const Key('your-hand')), findsOneWidget);
    expect(find.byKey(const Key('spotlight-label')), findsOneWidget);
    // The label says the pot is split and names both winners.
    expect(
      find.text('Split pot \u2013 Alice & Bob: Pair of Aces'),
      findsOneWidget,
    );
    // The main pot is the one on display.
    final pot = tester.widget<Container>(find.byKey(const ValueKey('pot-0')));
    expect((pot.decoration as BoxDecoration).color, potGold);
  });
}

void _phoneTests() {
  /// Nine players, everyone with cards, a bet and the longest badges.
  TableSessionState full({String status = 'active'}) {
    final snap = fixtureSnapshot();
    final bob = snap.seats.firstWhere((sv) => sv.seat == 4).player!;
    return TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap.copyWith(
        hand: snap.hand!.copyWith(buttonSeat: 3, toActSeat: 0),
        seats: [
          for (var i = 0; i < 9; i++)
            i == 0
                ? snap.seats.first
                : SeatView(
                    seat: i,
                    player: bob.copyWith(
                      id: 'p$i',
                      name: 'Maximilian-Alexander',
                      stack: 1234567,
                      betThisStreet: 120000,
                      status: status,
                      allIn: true,
                      connected: i.isEven,
                      lastAction: const LastAction(
                        kind: 'raise',
                        amount: 120000,
                      ),
                    ),
                  ),
        ],
      ),
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
  }

  for (final size in const [Size(390, 515), Size(360, 380), Size(320, 420)]) {
    testWidgets('nine players do not cover each other at $size', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Center(
            child: SizedBox.fromSize(
              size: size,
              child: TableView(session: full()),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final seats = [
        for (var i = 0; i < 9; i++)
          tester.getRect(
            find.byWidgetPredicate((w) => w is SeatWidget && w.seat == i),
          ),
      ];
      final table = tester.getRect(find.byType(TableView));
      final pot = tester.getRect(find.byKey(const ValueKey('pot-0')));
      for (final (i, a) in seats.indexed) {
        // Half a pixel for rounding in the scaled boxes.
        expect(table.inflate(0.5).contains(a.topLeft), isTrue);
        expect(table.inflate(0.5).contains(a.bottomRight), isTrue);
        expect(a.overlaps(pot), isFalse, reason: 'seat $i, pot');
        for (final b in seats.skip(i + 1)) {
          expect(a.deflate(0.5).overlaps(b), isFalse, reason: 'seat $i');
        }
        // The bet belongs to the seat, so it cannot land on a neighbour.
        if (i > 0) {
          final pill = tester.getRect(find.byKey(ValueKey('pill-$i')));
          expect(a.inflate(0.5).contains(pill.topLeft), isTrue);
          expect(a.inflate(0.5).contains(pill.bottomRight), isTrue);
        }
      }
      expect(find.byKey(const ValueKey('marker-3')), findsOneWidget);
    });
  }
}

void _pillTests() {
  testWidgets('pills keep apart on a low, wide table', (tester) async {
    tester.view.physicalSize = const Size(1440, 424);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final snap = fixtureSnapshot();
    final bob = snap.seats.firstWhere((sv) => sv.seat == 4).player!;
    await tester.pumpWidget(
      wrap(
        TableView(
          session: TableSessionState(
            connection: const WsState(status: WsStatus.ready),
            snapshot: snap.copyWith(
              hand: snap.hand!.copyWith(toActSeat: null),
              seats: [
                for (var i = 0; i < 9; i++)
                  SeatView(
                    seat: i,
                    player: bob.copyWith(
                      id: 'p$i',
                      betThisStreet: 12000,
                      lastAction: const LastAction(
                        kind: 'raise',
                        amount: 12000,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final pills = [
      for (var i = 0; i < 9; i++)
        tester.getRect(find.byKey(ValueKey('pill-$i'))),
    ];
    final pot = tester.getRect(find.byKey(const ValueKey('pot-0')));
    for (final (i, a) in pills.indexed) {
      expect(a.overlaps(pot), isFalse, reason: 'pill $i on the pot');
      for (final b in pills.skip(i + 1)) {
        expect(a.overlaps(b), isFalse, reason: 'pill $i: $a $b');
      }
    }
  });

  testWidgets('a call settles into the chips in front, then goes', (
    tester,
  ) async {
    Widget pill({LastAction? action, int bet = 0, String street = 'preflop'}) =>
        wrap(
          Center(
            child: SeatPill(
              seat: 1,
              role: SeatRole.bigBlind,
              action: action,
              bet: bet,
              street: street,
              bigBlind: 100,
              chipDisplay: ChipDisplay.coins,
              stacks: false,
              compact: false,
            ),
          ),
        );
    const call = LastAction(kind: 'call', amount: 200);
    await tester.pumpWidget(pill(bet: 100));
    expect(find.text('100'), findsOneWidget);
    await tester.pumpWidget(pill(action: call, bet: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Call 200'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Call 200'), findsNothing);
    expect(find.text('300'), findsOneWidget);
    // The next street: nothing of the call is left, the marker stays.
    await tester.pumpWidget(pill(action: call, street: 'flop'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('300'), findsNothing);
    expect(find.text('Call 200'), findsNothing);
    expect(find.byKey(const ValueKey('marker-1')), findsOneWidget);
    // Coming back to the page mid-hand does not bring it back either.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(pill(action: call, street: 'flop'));
    expect(find.text('Call 200'), findsNothing);
    // A call that closes a street is still written out for a moment.
    const last = LastAction(kind: 'call', amount: 400);
    await tester.pumpWidget(pill(street: 'flop'));
    await tester.pumpWidget(pill(action: last, street: 'turn'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Call 400'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Call 400'), findsNothing);
  });
}

void _markerTests() {
  testWidgets('dealer and blind markers sit on the felt, not on the seat', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    // Fixture: button seat 3 (empty), SB seat 4 (Bob), BB seat 0 (Alice).
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('marker-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-3')), findsNothing);
    expect(find.text('BB'), findsOneWidget);
    expect(find.text('SB'), findsOneWidget);
    // Inside the felt, away from the seat box.
    final table = tester.getRect(find.byType(TableView));
    final bb = tester.getCenter(find.byKey(const ValueKey('marker-0')));
    final seat = tester.getRect(
      find.byWidgetPredicate((w) => w is SeatWidget && w.seat == 0),
    );
    expect(seat.contains(bb), isFalse);
    expect(
      (bb - table.center).distance,
      lessThan((seat.center - table.center).distance),
    );
  });

  testWidgets('bets, pots and seats are drawn as chip stacks', (tester) async {
    final snap = fixtureSnapshot();
    Widget view(TableSessionState session) => wrap(
      SizedBox(width: 1000, height: 600, child: TableView(session: session)),
    );
    // Bob's 300 on the felt is a stack next to the amount.
    await tester.pumpWidget(
      view(
        TableSessionState(
          connection: const WsState(status: WsStatus.ready),
          snapshot: snap,
          identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('bet-stack-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('pot-stack-0')), findsOneWidget);
    expect(find.byKey(const Key('seat-stack-4')), findsOneWidget);
  });

  testWidgets('only the seats in use are laid out, evenly spaced', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    // The rotating layout (fixed seats off) spaces only the taken seats.
    Future<void> show(Snapshot s) async {
      await tester.pumpWidget(
        wrap(
          SizedBox(
            width: 1000,
            height: 600,
            child: TableView(
              session: TableSessionState(
                connection: const WsState(status: WsStatus.ready),
                snapshot: s,
                identity: const YouIdentity(
                  role: 'player',
                  playerId: 'p1',
                  seat: 0,
                ),
              ),
            ),
          ),
          overrides: [fixedSeatsProvider.overrideWith(_Rotating.new)],
        ),
      );
      await tester.pump();
    }

    // Two players: the viewer at the bottom, the other straight across,
    // and a single free seat to move to.
    await show(snap);
    final alice = tester.getCenter(find.text('Alice'));
    final bob = tester.getCenter(find.text('Bob'));
    expect(alice.dx, closeTo(bob.dx, 40));
    expect(bob.dy, lessThan(alice.dy - 300));
    expect(find.text('Empty'), findsOneWidget);

    // Four players (seats 0, 2, 4, 6 of nine): the quarters of the felt,
    // in table order clockwise from the viewer.
    PlayerView player(String id, String name) => snap.seats
        .firstWhere((sv) => sv.seat == 4)
        .player!
        .copyWith(id: id, name: name);
    final four = snap.copyWith(
      seats: [
        snap.seats.first,
        SeatView(seat: 2, player: player('p2', 'Carol')),
        snap.seats.firstWhere((sv) => sv.seat == 4),
        SeatView(seat: 6, player: player('p6', 'Dave')),
        const SeatView(seat: 1, player: null),
      ],
    );
    await show(four);
    final carol = tester.getCenter(find.text('Carol'));
    final dave = tester.getCenter(find.text('Dave'));
    final top = tester.getCenter(find.text('Bob'));
    // Carol is next clockwise from the viewer (the left side), Dave last
    // (the right side), both at mid height.
    expect(carol.dx, lessThan(top.dx - 200));
    expect(dave.dx, greaterThan(top.dx + 200));
    expect(carol.dy, closeTo(dave.dy, 20));
    expect(find.text('Empty'), findsOneWidget);
  });

  testWidgets('chip stacks can be switched off for numbers only', (
    tester,
  ) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(width: 1000, height: 600, child: TableView(session: session)),
        overrides: [chipStacksProvider.overrideWith(_NoStacks.new)],
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('bet-stack-4')), findsNothing);
    expect(find.byKey(const ValueKey('pot-stack-0')), findsNothing);
    expect(find.byKey(const Key('seat-stack-4')), findsNothing);
    // The amounts are still there.
    expect(find.text('300'), findsWidgets);
  });

  testWidgets('the hand line follows the placement preference', (tester) async {
    final snap = fixtureSnapshot();
    final session = TableSessionState(
      connection: const WsState(status: WsStatus.ready),
      snapshot: snap,
      identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: wrap(
          SizedBox(
            width: 1000,
            height: 600,
            child: TableView(session: session),
          ),
        ),
      ),
    );
    await tester.pump();
    // Below the table by default: nothing on the felt.
    expect(find.byKey(const Key('your-hand')), findsNothing);
    container.read(handLineProvider.notifier).set(HandLinePlacement.board);
    await tester.pump();
    expect(find.byKey(const Key('your-hand')), findsOneWidget);
    container.read(handLineProvider.notifier).set(HandLinePlacement.off);
    await tester.pump();
    expect(find.byKey(const Key('your-hand')), findsNothing);
  });
}

void _handHighlightTests() {
  /// A board that makes its own hand: trip sevens with an ace on the end.
  /// Alice's king is the card that does nothing, which is the whole point
  /// of the highlight.
  Snapshot sevens() {
    final snap = fixtureSnapshot();
    return snap.copyWith(
      hand: snap.hand!.copyWith(
        street: 'river',
        board: ['7c', '7d', '7h', '2d', 'Ah'],
        toActSeat: null,
      ),
      you: snap.you.copyWith(
        options: null,
        handDescription: 'Full House, Sevens over Aces',
        bestCards: ['7c', '7d', '7h', 'As', 'Ah'],
      ),
    );
  }

  TableSessionState session(Snapshot snap) => TableSessionState(
    connection: const WsState(status: WsStatus.ready),
    snapshot: snap,
    identity: const YouIdentity(role: 'player', playerId: 'p1', seat: 0),
  );

  Set<String?> ringed(WidgetTester tester) => tester
      .widgetList<PlayingCardWidget>(find.byType(PlayingCardWidget))
      .where((c) => c.highlighted)
      .map((c) => c.card)
      .toSet();

  final ringing = [handHighlightProvider.overrideWith(_Highlighting.new)];

  testWidgets('your own five is ringed while you are playing it', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(session: session(sevens())),
        ),
        overrides: ringing,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    // The board's three sevens and the ace it pairs — Alice's king plays no
    // part and is left plain.
    expect(ringed(tester), {'7c', '7d', '7h', 'As', 'Ah'});
    final rings = tester
        .widgetList<PlayingCardWidget>(find.byType(PlayingCardWidget))
        .where((c) => c.highlighted)
        .map((c) => c.highlightColor)
        .toSet();
    // Teal, never the winner's gold and never the theme's near-white
    // primary, which would disappear on a card face.
    expect(rings, {handRing});
    expect(
      Theme.of(tester.element(find.byType(TableView))).colorScheme.primary,
      isNot(handRing),
    );
  });

  testWidgets('a pot being presented takes the felt back', (tester) async {
    final snap = sevens();
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(
            session: session(snap).copyWith(
              winners: const {4},
              best: const {
                4: ['7c', '7d', '7h', '2d', 'Ah'],
              },
            ),
          ),
        ),
        overrides: ringing,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    // Bob's winning five, in gold; Alice's ace is no longer ringed.
    expect(ringed(tester), {'7c', '7d', '7h', '2d', 'Ah'});
    expect(ringed(tester), isNot(contains('As')));
  });

  testWidgets('a folded hand is not ringed', (tester) async {
    final snap = sevens();
    final folded = snap.copyWith(
      seats: [
        for (final sv in snap.seats)
          sv.seat == 0
              ? sv.copyWith(player: sv.player?.copyWith(folded: true))
              : sv,
      ],
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(session: session(folded)),
        ),
        overrides: ringing,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(ringed(tester), isEmpty);
  });

  testWidgets('nobody is ringed who has not asked to be', (tester) async {
    // The default: the table names the hand and rings nothing. The ring
    // arrives with the help a player picks when they join.
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 1000,
          height: 600,
          child: TableView(session: session(sevens())),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(ringed(tester), isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/core/ws_client.dart';
import 'package:showdown/features/table/table_session.dart';
import 'package:showdown/features/table/widgets/side_panel.dart';
import 'package:showdown/protocol/protocol.dart';

import 'test_helpers.dart';

void main() {
  Widget panel(double width) => wrap(
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        height: 560,
        child: SidePanel(
          tableId: 'k7m2p9xq4w',
          tab: PanelTab.chat,
          onTabChanged: (_) {},
          chatFocusNode: FocusNode(),
          onSendChat: (_) {},
          settings: (_) => const SizedBox.shrink(),
        ),
      ),
    ),
  );

  for (final width in [320.0, 380.0]) {
    testWidgets('all four tabs open, on a phone without scrolling: $width px', (
      tester,
    ) async {
      // Phones get icons, everybody else the names.
      final phone = width < 380;
      tester.view.physicalSize = Size(phone ? width : 1024, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(panel(width));
      await tester.pump();
      for (final tab in PanelTab.values.reversed) {
        final button = find.byKey(ValueKey('tab-${tab.name}'));
        final rect = tester.getRect(button);
        // The test font is far wider than the real one, so only the icons
        // can be measured here.
        if (phone) expect(rect.right, lessThanOrEqualTo(width));
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tap(button);
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Settings'), phone ? findsNothing : findsOneWidget);
      expect(find.byKey(const Key('chat-input')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('hands and streets stand out in the log', (tester) async {
    LogEntry entry(Map<String, dynamic> event) => LogEntry(
      handNumber: 12,
      event: GameEvent.fromJson({'seq': 1, 'ts': 1789000000000, ...event}),
      names: const {0: 'Alice', 4: 'Bob'},
    );
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 380,
          height: 560,
          child: HandLog(
            session: TableSessionState(
              connection: const WsState(status: WsStatus.ready),
              snapshot: fixtureSnapshot(),
              log: [
                entry({'kind': 'hand_started', 'button_seat': 4}),
                entry({'kind': 'action', 'seat': 4, 'action': 'check'}),
                entry({
                  'kind': 'street_dealt',
                  'street': 'flop',
                  'cards': ['Ah', '7c', '2d'],
                }),
              ],
            ),
          ),
        ),
      ),
    );
    final muted = Theme.of(tester.element(find.byType(HandLog)))
        .colorScheme
        .muted;
    bool standsOut(String text) => tester
        .widgetList<Container>(
          find.ancestor(
            of: find.textContaining(text),
            matching: find.byType(Container),
          ),
        )
        .any((c) => (c.decoration as BoxDecoration?)?.color == muted);
    expect(standsOut('Hand #12'), isTrue);
    expect(standsOut('Flop'), isTrue);
    expect(standsOut('Bob checks'), isFalse);
  });
}

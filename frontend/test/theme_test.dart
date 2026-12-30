import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/app/component_themes.dart';
import 'package:showdown/app/l10n.dart';
import 'package:showdown/app/theme.dart';
import 'package:showdown/features/table/widgets/action_bar.dart';

import 'test_helpers.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [('dark', darkTheme), ('light', lightTheme)]) {
    testWidgets('$name: text reads on the surfaces it is used on', (
      tester,
    ) async {
      late AppColors colors;
      await tester.pumpWidget(
        ShadcnApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              colors = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final c = theme.colorScheme;
      final pairs = <String, (Color, Color)>{
        for (final (surface, bg) in [
          ('background', c.background),
          ('card', c.card),
          ('popover', c.popover),
          ('muted', c.muted),
        ]) ...{
          'foreground on $surface': (c.foreground, bg),
          'muted on $surface': (c.mutedForeground, bg),
          'primary on $surface': (c.primary, bg),
          'destructive on $surface': (c.destructive, bg),
        },
        'warning on card': (colors.warning, c.card),
        'primary fill': (colors.primarySolidForeground, colors.primarySolid),
        'primary fill, hovered': (
          colors.primarySolidForeground,
          colors.primarySolidHover,
        ),
        'destructive fill': (
          colors.destructiveSolidForeground,
          colors.destructiveSolid,
        ),
        'destructive fill, hovered': (
          colors.destructiveSolidForeground,
          colors.destructiveSolidHover,
        ),
        'tooltip': (c.primaryForeground, c.foreground),
      };
      for (final MapEntry(:key, :value) in pairs.entries) {
        expect(
          _contrast(value.$1, value.$2),
          greaterThanOrEqualTo(4.5),
          reason: key,
        );
      }
    });
  }

  test('the fonts the theme names are bundled', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final family in [uiFont, headingFont, monoFont]) {
      expect(pubspec, contains('family: $family\n'));
    }
    final assets = RegExp(r'asset: (assets/fonts/\S+)').allMatches(pubspec);
    expect(assets, isNotEmpty);
    for (final m in assets) {
      expect(File(m.group(1)!).existsSync(), isTrue, reason: m.group(1));
    }
  });

  testWidgets('only the button that sends the amount is filled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final key = GlobalKey<ActionBarState>();
    await tester.pumpWidget(
      wrap(
        ActionBar(
          key: key,
          snapshot: fixtureSnapshot(),
          isPlayer: true,
          myStatus: 'active',
          textFieldFocusChanged: (_) {},
          callbacks: ActionCallbacks(
            act: (_, {amount}) {},
            rebuy: () {},
            sitOut: () {},
            sitIn: () {},
            showCards: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const solid = Color(0xFF006338);
    Iterable<Color?> fills(String button) => tester
        .widgetList<OverflowDecoratedBox>(
          find.descendant(
            of: find.byKey(Key(button)),
            matching: find.byType(OverflowDecoratedBox),
          ),
        )
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color);
    const buttons = ['action-fold', 'action-check-call', 'action-raise'];

    final neutral = darkTheme.colorScheme.secondary;
    for (final b in buttons) {
      expect(fills(b), contains(neutral), reason: b);
      expect(fills(b), isNot(contains(solid)), reason: b);
    }
    final before = [
      for (final b in buttons) tester.getSize(find.byKey(Key(b))),
    ];

    key.currentState!.openRaise();
    await tester.pumpAndSettle();
    expect(fills('action-fold'), contains(neutral));
    expect(fills('action-check-call'), contains(neutral));
    expect(fills('action-raise'), contains(solid));
    // Filled or not, the three slots keep their size.
    expect([
      for (final b in buttons) tester.getSize(find.byKey(Key(b))),
    ], before);

    await tester.tap(find.byKey(const Key('raise-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('raise-control')), findsNothing);
    expect(fills('action-raise'), isNot(contains(solid)));
  });

  testWidgets('a phone shows the whole call amount while raising', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    for (final MapEntry(key: family, value: file) in {
      uiFont: 'Inter-Medium',
      monoFont: 'SourceCodePro-Regular',
    }.entries) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await tester.runAsync(loader.load);
    }
    final key = GlobalKey<ActionBarState>();
    final s = fixtureSnapshot();
    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(
        wrap(
          ActionBar(
            key: key,
            snapshot: s.copyWith(
              you: s.you.copyWith(options: s.you.options!.copyWith(call: 1200)),
            ),
            isPlayer: true,
            myStatus: 'active',
            textFieldFocusChanged: (_) {},
            callbacks: ActionCallbacks(
              act: (_, {amount}) {},
              rebuy: () {},
              sitOut: () {},
              sitIn: () {},
              showCards: (_) {},
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();
      key.currentState!.openRaise();
      await tester.pumpAndSettle();
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('action-check-call')),
          matching: find.byType(RichText),
        ),
      );
      expect(label.text.toPlainText(), contains(RegExp('1[.,]200')));
      expect(label.didExceedMaxLines, isFalse, reason: '$locale');
      expect(
        label.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(label.size.width + 0.5),
        reason: '$locale: ${label.text.toPlainText()}',
      );
      expect(find.byKey(const Key('raise-cancel')), findsOneWidget);
    }
  });

  testWidgets('the component looks sit above the pages', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox.shrink()));
    expect(find.byType(AppComponentThemes), findsOneWidget);
  });
}

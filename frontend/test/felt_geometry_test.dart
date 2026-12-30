import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:showdown/features/table/widgets/phone_layout.dart';
import 'package:showdown/features/table/widgets/seat_pill.dart';
import 'package:showdown/features/table/widgets/seat_widget.dart';
import 'package:showdown/features/table/widgets/table_view.dart';

/// Whether [p] lies inside the stadium [felt] (rectangle with round ends).
bool _inFelt(Rect felt, Offset p) {
  final h = felt.height / 2;
  final half = math.max(0.0, felt.width / 2 - h);
  final x = (p.dx - felt.center.dx).clamp(-half, half);
  return (p - Offset(felt.center.dx + x, felt.center.dy)).distance <= h;
}

void main() {
  for (final (size, seats) in [
    (const Size(1020, 758), 9),
    (const Size(1300, 700), 10),
    (const Size(700, 400), 9),
  ]) {
    test('the felt clears every seat box at $size with $seats seats', () {
      final compact = size.width < 700 || size.height < 480;
      final seatW = math.min(compact ? 84.0 : 112.0, size.width / 4.4);
      final seatH = math.min(compact ? 150.0 : 180.0, size.height / 3.2);
      final oval = Rect.fromLTWH(
        seatW / 2 + 4,
        seatH / 2 + 4,
        math.max(40, size.width - seatW - 8),
        math.max(40, size.height - seatH - 8),
      );
      final boxes = <Rect>[];
      for (var pos = 0; pos < seats; pos++) {
        final p = TableView.seatPoint(pos, seats, oval);
        boxes.add(
          Rect.fromLTWH(
            (p.dx - seatW / 2).clamp(0.0, size.width - seatW),
            (p.dy - seatH / 2).clamp(0.0, size.height - seatH),
            seatW,
            seatH,
          ),
        );
      }
      final felt = feltRect(
        oval: oval,
        boxes: boxes,
        seatW: seatW,
        seatH: seatH,
        compact: compact,
      );
      // No box edge point may be inside the felt.
      for (final b in boxes) {
        for (var t = 0.0; t <= 1.0; t += 0.05) {
          final pts = [
            Offset(b.left + b.width * t, b.top),
            Offset(b.left + b.width * t, b.bottom),
            Offset(b.left, b.top + b.height * t),
            Offset(b.right, b.top + b.height * t),
          ];
          for (final p in pts) {
            expect(_inFelt(felt, p), isFalse, reason: 'box $b touches $felt');
          }
        }
      }
      // And the felt is still a usable table, not a dot.
      expect(felt.width, greaterThan(size.width * 0.45));
      expect(felt.height, greaterThan(size.height * 0.2));
      expect(felt.width, greaterThanOrEqualTo(felt.height));
      // Every seat's pill starts out on the felt.
      for (final b in boxes) {
        final pill = pillCenter(felt, b.center, const Size(90, 26), Rect.zero);
        expect(_inFelt(felt, pill), isTrue);
      }
    });
  }

  test('a pill moves off the board and the pots, towards its seat', () {
    // The raise control is open: the felt is barely taller than the board.
    const felt = Rect.fromLTWH(300, 250, 850, 137);
    final keepOut = Rect.fromCenter(
      center: felt.center,
      width: 270,
      height: 106,
    );
    const size = Size(120, 26);
    for (final seat in [const Offset(725, 480), const Offset(725, 150)]) {
      final c = pillCenter(felt, seat, size, keepOut);
      final pill = Rect.fromCenter(center: c, width: 120, height: 26);
      expect(pill.overlaps(keepOut), isFalse);
      expect((c.dy - felt.center.dy).sign, (seat.dy - felt.center.dy).sign);
      // Not further than it has to: it stays off the seat's cards.
      expect(pill.top, greaterThan(felt.top - 14));
      expect(pill.bottom, lessThan(felt.bottom + 14));
    }
  });

  // The table area of phones and narrow windows, with the raise control
  // closed and open.
  for (final size in const [
    Size(320, 420),
    Size(360, 400),
    Size(375, 340),
    Size(390, 515),
    Size(390, 629),
    Size(430, 700),
    Size(660, 420),
    Size(660, 800),
  ]) {
    test('no seat touches another or the felt at $size', () {
      for (var count = 1; count <= 10; count++) {
        for (final uiScale in [1.0, 1.3]) {
          final layout = PhoneLayout.of(
            size: size,
            count: count,
            seatHeight: SeatWidget.compactHeight(uiScale),
          );
          final why = '$count seats, scale $uiScale, at $size';
          expect(layout.seats, hasLength(count), reason: why);
          expect(layout.felt.width, greaterThan(110), reason: why);
          expect(layout.felt.height, greaterThanOrEqualTo(90), reason: why);
          for (final (i, a) in layout.seats.indexed) {
            expect(a.left, greaterThanOrEqualTo(0), reason: why);
            expect(a.top, greaterThanOrEqualTo(0), reason: why);
            expect(a.right, lessThanOrEqualTo(size.width), reason: why);
            expect(a.bottom, lessThanOrEqualTo(size.height), reason: why);
            expect(a.overlaps(layout.felt), isFalse, reason: '$i: $why');
            for (final b in layout.seats.skip(i + 1)) {
              expect(a.overlaps(b), isFalse, reason: '$i: $why');
            }
          }
          // The first seat is the bottom centre, the second to its left.
          expect(layout.seats.first.center.dx, size.width / 2);
          if (count > 2) {
            expect(layout.seats[1].center.dx, lessThan(size.width / 2));
          }
        }
      }
    });
  }

  // A phone on its side, the raise control closed and open.
  for (final size in const [Size(844, 165), Size(740, 120), Size(844, 65)]) {
    test('a low table puts everybody in one row at $size', () {
      for (var count = 1; count <= 10; count++) {
        final layout = PhoneLayout.of(
          size: size,
          count: count,
          seatHeight: SeatWidget.compactHeight(1),
        );
        final all = [...layout.seats, layout.felt];
        expect(all, hasLength(count + 1));
        for (final (i, a) in all.indexed) {
          final why = '$i of $count at $size: $a';
          expect(a.left, greaterThanOrEqualTo(0), reason: why);
          expect(a.right, lessThanOrEqualTo(size.width), reason: why);
          expect(a.top, greaterThanOrEqualTo(0), reason: why);
          expect(a.bottom, lessThanOrEqualTo(size.height), reason: why);
          for (final b in all.skip(i + 1)) {
            expect(a.deflate(0.01).overlaps(b), isFalse, reason: why);
          }
        }
      }
    });
  }
}

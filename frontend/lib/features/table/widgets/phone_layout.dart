import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Where the seats and the felt go on a narrow table. An ellipse is too
/// slim there: neighbours on it cover each other's cards. So the seats stand
/// in a column on each side, with one or two across the top and the first
/// seat at the bottom, and the felt takes the middle.
///
/// With hardly any height left (a phone on its side) everybody sits in one
/// row with the felt in the middle of it.
///
/// Every seat has a box of its own that touches no other box and not the
/// felt. When the height runs short (the raise control is open, a small
/// phone) all seats shrink together by [scale].
class PhoneLayout {
  const PhoneLayout._({
    required this.seats,
    required this.felt,
    required this.scale,
  });

  /// The width a seat is drawn at before [scale].
  static const double seatWidth = 84;

  static const double _side = 4;
  static const double _gap = 6;
  static const double _air = 6;

  /// Tables lower than this put everything in one row.
  static const double rowBelow = 260;

  /// Height that stays for the board and the pots.
  static const double _feltMin = 100;

  /// One box per seat, clockwise from the bottom centre.
  final List<Rect> seats;
  final Rect felt;
  final double scale;

  factory PhoneLayout.of({
    required Size size,
    required int count,
    required double seatHeight,
  }) {
    if (size.height < rowBelow) return _row(size, count, seatHeight);
    final others = math.max(0, count - 1);
    // Two others face each other across the table; otherwise the top takes
    // one or two, whatever leaves the columns equally long.
    final top = others == 0 || others == 2 ? 0 : (others.isEven ? 2 : 1);
    final column = (others - top) ~/ 2;
    final height = size.height - 2 * _air;

    var scale = 1.0;
    if (column > 0) {
      scale = math.min(scale, (height / column - 2) / seatHeight);
      scale = math.min(
        scale,
        (size.width - 2 * _side - 2 * _gap) /
            ((2 + math.max(1, top)) * seatWidth),
      );
    }
    final rows = top > 0 ? 2 : 1;
    scale = math.min(
      scale,
      (height - _feltMin - rows * _gap) / (rows * seatHeight),
    );
    scale = scale.clamp(0.4, 1.0);
    final w = seatWidth * scale;
    final h = seatHeight * scale;

    Rect box(double centerX, double centerY) =>
        Rect.fromCenter(center: Offset(centerX, centerY), width: w, height: h);

    // The columns do not use the full height while they need not, so the
    // ring still reads as round.
    final step = column == 0
        ? 0.0
        : math.min(height / column, math.max(h + 2, height / (column + 0.6)));
    double columnY(int fromTop) =>
        size.height / 2 + (fromTop - (column - 1) / 2) * step;
    final leftX = _side + w / 2;
    final rightX = size.width - leftX;
    final innerLeft = column > 0 ? _side + w + _gap : 20.0;
    final innerWidth = size.width - 2 * innerLeft;
    final feltTop = top > 0 ? _air + h + _gap : _air + _gap;

    return PhoneLayout._(
      scale: scale,
      seats: [
        if (count > 0) box(size.width / 2, size.height - _air - h / 2),
        for (var i = column - 1; i >= 0; i--) box(leftX, columnY(i)),
        for (var i = 0; i < top; i++)
          box(innerLeft + innerWidth * (2 * i + 1) / (2 * top), _air + h / 2),
        for (var i = 0; i < column; i++) box(rightX, columnY(i)),
      ],
      felt: Rect.fromLTRB(
        innerLeft,
        feltTop,
        size.width - innerLeft,
        math.max(feltTop + 40, size.height - _air - h - _gap),
      ),
    );
  }

  static PhoneLayout _row(Size size, int count, double seatHeight) {
    final feltW = math.min(190.0, size.width * 0.3);
    final free = size.width - 2 * _side - feltW - 2 * _gap;
    final scale = math
        .min(
          (size.height - 2 * _air) / seatHeight,
          free / math.max(1, count) / seatWidth,
        )
        .clamp(0.1, 1.0);
    final w = seatWidth * scale;
    final h = seatHeight * scale;
    final step = math.min(free / math.max(1, count), w * 1.25);
    // The ring cut open opposite the first seat: it and the next ones
    // clockwise go from the felt to the left, the others to the right.
    final left = (count + 1) ~/ 2;
    final right = count - left;
    final felt = Rect.fromCenter(
      center: Offset(
        size.width / 2 + (left - right) * step / 2,
        size.height / 2,
      ),
      width: feltW,
      height: size.height - 2 * _air,
    );
    Rect box(double centerX) => Rect.fromCenter(
      center: Offset(centerX, size.height / 2),
      width: w,
      height: h,
    );
    return PhoneLayout._(
      scale: scale,
      seats: [
        for (var i = 0; i < left; i++) box(felt.left - _gap - (i + 0.5) * step),
        for (var i = right - 1; i >= 0; i--)
          box(felt.right + _gap + (i + 0.5) * step),
      ],
      felt: felt,
    );
  }
}

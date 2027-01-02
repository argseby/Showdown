// The badge "Powered by kiunke.dev" with the state and the version of an app.
//
// Made by muffin-website/source/badge/make.py in the websites repository, which draws
// the same badge for the websites. Every app has its own copy. Change it there.
//
// The texts are outlines, so the badge looks the same in every app and needs no font.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

class KiunkeBadge extends StatefulWidget {
  const KiunkeBadge({
    super.key,
    required this.version,
    required this.dark,
    required this.onOpen,
    this.app = '',
    this.source,
  });

  /// The version that is running, with or without "v" in front. Anything that is not a
  /// number, such as "dev", is not shown.
  final String version;
  final bool dark;

  /// Opens https://kiunke.dev.
  final VoidCallback onOpen;

  /// The id of the app at [source].
  final String app;

  /// Where the states of the apps are. Without it, or without an answer, the badge only
  /// shows the version.
  final Uri? source;

  @override
  State<KiunkeBadge> createState() => _KiunkeBadgeState();
}

class _KiunkeBadgeState extends State<KiunkeBadge> with WidgetsBindingObserver {
  static const _keep = Duration(minutes: 5);

  Timer? _timer;
  bool _visible = true;

  /// What is known, and since when. The time makes the badge look again even without
  /// news, because a state may have become too old.
  final _states = ValueNotifier<(DateTime?, _States)>((null, const {}));
  final _focused = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.source != null) _timer = Timer.periodic(_keep, (_) => _load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False on a page or tab that is behind another one.
    _visible = TickerMode.valuesOf(context).enabled;
    _load();
  }

  @override
  void didUpdateWidget(KiunkeBadge old) {
    super.didUpdateWidget(old);
    if (old.source == widget.source) return;
    _timer?.cancel();
    _timer = null;
    _states.value = (null, const {});
    if (widget.source != null) _timer = Timer.periodic(_keep, (_) => _load());
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _load();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _states.dispose();
    _focused.dispose();
    super.dispose();
  }

  /// Asks only while someone can see the badge, and at most every five minutes.
  Future<void> _load() async {
    final source = widget.source;
    final life = WidgetsBinding.instance.lifecycleState;
    if (source == null || !_visible) return;
    if (life != null && life != AppLifecycleState.resumed) return;
    final states = await _Answer.of(source, _keep);
    if (mounted && source == widget.source) {
      _states.value = (DateTime.now(), states);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_states, _focused]),
    builder: (context, _) => _badge(context),
  );

  Widget _badge(BuildContext context) {
    final found = _states.value.$2[widget.app];
    final state = found != null && found.until.isAfter(DateTime.now())
        ? found.state
        : null;
    final plain = widget.version.replaceFirst(RegExp('^v'), '');
    final version = RegExp(r'^\d[\d.]{0,11}$').hasMatch(plain) ? plain : '';
    final drawing = _Drawing(state, version, widget.dark);
    final scale = (MediaQuery.textScalerOf(context).scale(13) / 13).clamp(
      1.0,
      2.0,
    );
    // Who cannot reach the app does not need its version.
    final shown = state == _State.down ? '' : version;
    final label = [
      'Powered by kiunke.dev',
      if (state != null)
        '${state.label} $shown'.trim()
      else if (shown.isNotEmpty)
        'Version $shown',
    ].join(', ');
    return Semantics(
      link: true,
      label: label,
      onTap: widget.onOpen,
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (on) => _focused.value = on,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onOpen();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onOpen,
          // Makes it 48 high for a finger.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: CustomPaint(
                size: Size(drawing.width, _height) * scale,
                painter: _BadgePainter(drawing, _focused.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _State {
  up('Online', Color(0xff15803d), Color(0xff4ac47a)),
  degraded('Issues', Color(0xff8a5200), Color(0xfff2b544)),
  down('Offline', Color(0xffc8281e), Color(0xffff7f76));

  const _State(this.label, this.light, this.dark);
  final String label;
  final Color light;
  final Color dark;
}

typedef _States = Map<String, ({_State state, DateTime until})>;

/// What a server said last. All badges of an app share it.
class _Answer {
  const _Answer(this.until, this.states);

  static final _kept = <Uri, _Answer>{};
  static final _open = <Uri, Future<_States>>{};

  final DateTime until;
  final _States states;

  static Future<_States> of(Uri source, Duration keep) {
    final kept = _kept[source];
    if (kept != null && kept.until.isAfter(DateTime.now())) {
      return Future.value(kept.states);
    }
    return _open[source] ??= _ask(source, keep).whenComplete(() {
      _open.remove(source);
    });
  }

  static Future<_States> _ask(Uri source, Duration keep) async {
    try {
      final answer = await http.get(source).timeout(const Duration(seconds: 5));
      if (answer.statusCode != 200) throw const FormatException();
      final states = _read(
        jsonDecode(utf8.decode(answer.bodyBytes)) as List<dynamic>,
        _date(answer.headers['date']),
      );
      _kept[source] = _Answer(DateTime.now().add(keep), states);
      return states;
    } catch (_) {
      // Offline, no such address or a page instead of data. What was known stays until
      // it is too old.
      final states = _kept[source]?.states ?? const {};
      _kept[source] = _Answer(
        DateTime.now().add(const Duration(minutes: 1)),
        states,
      );
      return states;
    }
  }

  /// A state counts for 15 minutes. The clock of the server decides, not the one of the
  /// device. Muffin calls a state unknown after 5 minutes, and the servers keep an
  /// answer for up to 6 more.
  static _States _read(List<dynamic> apps, DateTime? now) {
    final states = <String, ({_State state, DateTime until})>{};
    for (final app in apps) {
      if (app case {
        'id': final String id,
        'status': {
          'status': final String name,
          'reported_at': final String reported,
        },
      }) {
        final state = _State.values.asNameMap()[name];
        final at = DateTime.tryParse(reported);
        if (state == null || at == null) continue;
        final age = (now ?? DateTime.now()).difference(at).abs();
        const most = Duration(minutes: 15);
        if (age >= most) continue;
        states[id] = (state: state, until: DateTime.now().add(most - age));
      }
    }
    return states;
  }

  /// The header "Date", such as "Sat, 02 Jan 2027 00:16:00 GMT".
  static DateTime? _date(String? header) {
    final parts = RegExp(r'(\d\d) (\w{3}) (\d{4}) (\d\d:\d\d:\d\d) GMT$')
        .firstMatch(header ?? '');
    if (parts == null) return null;
    const months = 'JanFebMarAprMayJunJulAugSepOctNovDec';
    final month = '${months.indexOf(parts[2]!) ~/ 3 + 1}'.padLeft(2, '0');
    return DateTime.tryParse('${parts[3]}-$month-${parts[1]}T${parts[4]}Z');
  }
}

/// The parts of the badge and where they are. The same numbers as in badge.js.
class _Drawing {
  _Drawing(_State? state, String version, this.dark) {
    const edge = _plainWidth - .5;
    final dim = dark ? const Color(0xffa3a3a3) : const Color(0xff6b6b6b);
    parts.add((_outline(_powered), dim));
    parts.add((_outline(_name), ink));
    if (state == null && version.isEmpty) return;

    divider = edge;
    var x = edge + 11.5;
    void word(String name, Color color) {
      final (outline, advance) = _glyphs[name]!;
      parts.add((_outline(outline).shift(Offset(x, 0)), color));
      x += advance;
    }

    if (state != null) {
      word(state.label.toUpperCase(), dark ? state.dark : state.light);
    }
    if (version.isNotEmpty && state != _State.down) {
      final left = (state != null ? x + 8.5 : edge + 8.5).roundToDouble();
      x = left + 7;
      for (final c in 'v$version'.split('')) {
        word(c, dim);
      }
      final size = (x + 7 - left).roundToDouble();
      tag = Rect.fromLTWH(left, 8, size, 18);
      x = left + size - 4;
    }
    width = (x + 12).roundToDouble();
  }

  final bool dark;
  final parts = <(Path, Color)>[];
  double width = _plainWidth;
  double? divider;
  Rect? tag;

  Color get ink => dark ? const Color(0xffffffff) : const Color(0xff0d0d0d);

  static final _outlines = <String, Path>{};

  /// A path of an SVG with the commands the outlines use.
  static Path _outline(String d) => _outlines[d] ??= () {
    final path = Path();
    var x = 0.0, y = 0.0;
    for (final m in RegExp('([MLHVQZ])([^MLHVQZ]*)').allMatches(d)) {
      final n = RegExp(r'-?[\d.]+')
          .allMatches(m[2]!)
          .map((n) => double.parse(n[0]!))
          .toList();
      if (m[1] == 'Z') path.close();
      // A command that repeats is only written once. Behind the start of a shape, more
      // points are lines.
      for (var i = 0; i < n.length;) {
        switch (m[1]) {
          case 'M' when i == 0:
            path.moveTo(x = n[i++], y = n[i++]);
          case 'M' || 'L':
            path.lineTo(x = n[i++], y = n[i++]);
          case 'H':
            path.lineTo(x = n[i++], y);
          case 'V':
            path.lineTo(x, y = n[i++]);
          case 'Q':
            path.quadraticBezierTo(n[i++], n[i++], x = n[i++], y = n[i++]);
        }
      }
    }
    return path;
  }();
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.drawing, this.focused);

  final _Drawing drawing;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = drawing.dark;
    canvas.scale(size.width / drawing.width);
    final box = RRect.fromLTRBR(
      .5,
      .5,
      drawing.width - .5,
      _height - .5,
      const Radius.circular(8.5),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = dark ? const Color(0xff3a3a3a) : const Color(0xffd6d6d3);
    canvas.drawRRect(
      box,
      Paint()..color = dark ? const Color(0xff171717) : const Color(0xffffffff),
    );
    if (drawing.divider case final x?) {
      canvas.drawLine(Offset(x, 1), Offset(x, _height - 1), line);
    }
    if (focused) {
      line
        ..color = drawing.ink
        ..strokeWidth = 2;
    }
    canvas.drawRRect(box, line);
    if (drawing.tag case final tag?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(tag, const Radius.circular(5)),
        Paint()
          ..color = dark ? const Color(0xff2a2a2a) : const Color(0xfff1f1ef),
      );
    }
    for (final (path, color) in drawing.parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => true;
}

const _height = 34.0;
const _plainWidth = 172.0;
const _powered =
    'M14.14 21.7V12.24H17.38Q18.48 12.24 19.2 12.65Q19.91 13.05 20.26 13.73Q20.6 14.41 20.6 15.25Q20.6 16.1 20.26 16.78Q19.91 17.47 19.2 17.87Q18.49 18.28 17.39 18.28H15.09V17.22H17.33Q18.08 17.22 18.54 16.96Q18.99 16.7 19.2 16.26Q19.4 15.81 19.4 15.25Q19.4 14.69 19.2 14.25Q18.99 13.81 18.53 13.56Q18.07 13.3 17.32 13.3H15.35V21.7ZM24.99 21.85Q24.03 21.85 23.3 21.4Q22.58 20.94 22.17 20.11Q21.76 19.29 21.76 18.2Q21.76 17.09 22.17 16.26Q22.58 15.43 23.3 14.97Q24.03 14.51 24.99 14.51Q25.97 14.51 26.7 14.97Q27.43 15.43 27.83 16.26Q28.24 17.09 28.24 18.2Q28.24 19.29 27.83 20.11Q27.43 20.94 26.7 21.4Q25.97 21.85 24.99 21.85ZM24.99 20.83Q25.71 20.83 26.17 20.46Q26.64 20.09 26.86 19.49Q27.08 18.89 27.08 18.2Q27.08 17.49 26.86 16.89Q26.64 16.28 26.17 15.91Q25.71 15.54 24.99 15.54Q24.28 15.54 23.83 15.91Q23.37 16.28 23.15 16.88Q22.92 17.49 22.92 18.2Q22.92 18.89 23.15 19.49Q23.37 20.09 23.83 20.46Q24.28 20.83 24.99 20.83ZM31.13 21.7 28.98 14.6H30.19L31.05 17.7Q31.23 18.34 31.43 19.14Q31.64 19.94 31.83 20.96H31.64Q31.83 19.99 32.02 19.18Q32.22 18.37 32.41 17.7L33.26 14.6H34.47L35.31 17.7Q35.49 18.35 35.68 19.16Q35.88 19.96 36.07 20.96H35.86Q36.07 19.97 36.27 19.17Q36.47 18.37 36.65 17.7L37.51 14.6H38.73L36.58 21.7H35.44L34.52 18.49Q34.38 18 34.25 17.49Q34.11 16.98 33.99 16.45Q33.86 15.92 33.73 15.37H33.98Q33.85 15.91 33.72 16.45Q33.59 16.98 33.46 17.5Q33.33 18.01 33.19 18.49L32.27 21.7ZM42.79 21.85Q41.76 21.85 41.02 21.4Q40.27 20.94 39.87 20.12Q39.47 19.3 39.47 18.21Q39.47 17.12 39.86 16.29Q40.25 15.45 40.97 14.98Q41.69 14.51 42.66 14.51Q43.22 14.51 43.77 14.7Q44.32 14.89 44.77 15.3Q45.22 15.72 45.48 16.4Q45.75 17.08 45.75 18.06V18.54H40.24V17.57H45.14L44.6 17.93Q44.6 17.23 44.38 16.69Q44.16 16.15 43.73 15.84Q43.3 15.53 42.66 15.53Q42.02 15.53 41.56 15.84Q41.1 16.16 40.86 16.66Q40.62 17.17 40.62 17.75V18.39Q40.62 19.17 40.9 19.72Q41.17 20.27 41.66 20.55Q42.15 20.84 42.8 20.84Q43.22 20.84 43.56 20.72Q43.9 20.6 44.15 20.35Q44.4 20.11 44.53 19.74L45.64 20.05Q45.47 20.58 45.08 20.99Q44.68 21.4 44.1 21.62Q43.52 21.85 42.79 21.85ZM47.26 21.7V14.6H48.36V15.7H48.44Q48.64 15.16 49.14 14.83Q49.65 14.5 50.28 14.5Q50.41 14.5 50.58 14.51Q50.76 14.51 50.86 14.52V15.67Q50.81 15.66 50.6 15.63Q50.4 15.61 50.17 15.61Q49.66 15.61 49.26 15.82Q48.86 16.03 48.63 16.4Q48.4 16.77 48.4 17.26V21.7ZM54.79 21.85Q53.76 21.85 53.02 21.4Q52.27 20.94 51.87 20.12Q51.46 19.3 51.46 18.21Q51.46 17.12 51.86 16.29Q52.25 15.45 52.97 14.98Q53.69 14.51 54.66 14.51Q55.22 14.51 55.77 14.7Q56.32 14.89 56.77 15.3Q57.22 15.72 57.48 16.4Q57.75 17.08 57.75 18.06V18.54H52.24V17.57H57.13L56.6 17.93Q56.6 17.23 56.38 16.69Q56.16 16.15 55.73 15.84Q55.3 15.53 54.66 15.53Q54.02 15.53 53.56 15.84Q53.1 16.16 52.86 16.66Q52.62 17.17 52.62 17.75V18.39Q52.62 19.17 52.89 19.72Q53.17 20.27 53.66 20.55Q54.15 20.84 54.8 20.84Q55.22 20.84 55.56 20.72Q55.9 20.6 56.15 20.35Q56.4 20.11 56.53 19.74L57.63 20.05Q57.47 20.58 57.08 20.99Q56.68 21.4 56.1 21.62Q55.52 21.85 54.79 21.85ZM61.92 21.85Q61.03 21.85 60.35 21.4Q59.68 20.95 59.29 20.13Q58.91 19.3 58.91 18.17Q58.91 17.05 59.3 16.23Q59.68 15.4 60.36 14.96Q61.04 14.51 61.92 14.51Q62.61 14.51 63.02 14.74Q63.43 14.97 63.65 15.26Q63.86 15.55 63.98 15.74H64.07V12.24H65.21V21.7H64.11V20.6H63.98Q63.86 20.8 63.64 21.09Q63.41 21.39 63 21.62Q62.59 21.85 61.92 21.85ZM62.09 20.83Q62.73 20.83 63.18 20.49Q63.62 20.15 63.85 19.55Q64.08 18.95 64.08 18.16Q64.08 17.37 63.86 16.78Q63.63 16.2 63.19 15.87Q62.74 15.54 62.09 15.54Q61.41 15.54 60.97 15.89Q60.52 16.23 60.3 16.83Q60.07 17.42 60.07 18.16Q60.07 18.9 60.3 19.51Q60.53 20.11 60.98 20.47Q61.43 20.83 62.09 20.83ZM73.91 21.85Q73.23 21.85 72.82 21.62Q72.41 21.39 72.19 21.09Q71.96 20.8 71.84 20.6H71.72V21.7H70.61V12.24H71.75V15.74H71.84Q71.96 15.55 72.18 15.26Q72.4 14.97 72.8 14.74Q73.21 14.51 73.9 14.51Q74.79 14.51 75.47 14.96Q76.14 15.4 76.53 16.23Q76.91 17.05 76.91 18.17Q76.91 19.3 76.53 20.13Q76.15 20.95 75.47 21.4Q74.8 21.85 73.91 21.85ZM73.74 20.83Q74.4 20.83 74.85 20.47Q75.3 20.11 75.52 19.51Q75.75 18.9 75.75 18.16Q75.75 17.42 75.53 16.83Q75.3 16.23 74.86 15.89Q74.41 15.54 73.74 15.54Q73.08 15.54 72.64 15.87Q72.19 16.2 71.97 16.78Q71.74 17.37 71.74 18.16Q71.74 18.95 71.97 19.55Q72.2 20.15 72.65 20.49Q73.09 20.83 73.74 20.83ZM78.07 24.27 78.37 23.28 78.49 23.31Q78.84 23.4 79.12 23.36Q79.41 23.32 79.64 23.08Q79.86 22.84 80.04 22.33L80.24 21.74L77.53 14.6H78.78L80.29 18.81Q80.53 19.47 80.7 20.12Q80.86 20.77 81.04 21.38H80.63Q80.81 20.77 80.98 20.12Q81.15 19.47 81.38 18.81L82.9 14.6H84.15L81.03 22.76Q80.82 23.32 80.51 23.69Q80.21 24.05 79.81 24.23Q79.41 24.4 78.91 24.4Q78.61 24.4 78.39 24.36Q78.16 24.32 78.07 24.27Z';
const _name =
    'M91.22 19.74V16.99H91.55L93.66 14.33H96.28L93.19 18.11H92.59ZM89.15 21.7V11.88H91.45V21.7ZM93.73 21.7 91.77 18.62 93.28 16.99 96.39 21.7ZM96.75 21.7V14.33H99.05V21.7ZM97.9 13.47Q97.41 13.47 97.06 13.14Q96.71 12.82 96.71 12.36Q96.71 11.89 97.06 11.57Q97.41 11.25 97.9 11.25Q98.39 11.25 98.74 11.57Q99.09 11.89 99.09 12.36Q99.09 12.82 98.74 13.14Q98.39 13.47 97.9 13.47ZM102.73 21.79Q101.96 21.79 101.38 21.45Q100.81 21.1 100.49 20.48Q100.18 19.85 100.18 19.02V14.33H102.48V18.58Q102.48 19.2 102.79 19.55Q103.11 19.9 103.68 19.9Q104.05 19.9 104.34 19.74Q104.62 19.58 104.77 19.27Q104.93 18.96 104.93 18.54V14.33H107.23V21.7H105.07L105.03 19.84H105.13Q104.85 20.72 104.28 21.26Q103.7 21.79 102.73 21.79ZM110.65 17.49V21.7H108.35V14.33H110.51L110.56 16.19H110.46Q110.73 15.31 111.31 14.77Q111.88 14.24 112.86 14.24Q113.63 14.24 114.2 14.58Q114.78 14.93 115.09 15.55Q115.41 16.17 115.41 17.01V21.7H113.11V17.45Q113.11 16.83 112.79 16.48Q112.47 16.13 111.91 16.13Q111.54 16.13 111.25 16.29Q110.97 16.45 110.81 16.76Q110.65 17.06 110.65 17.49ZM118.6 19.74V16.99H118.93L121.04 14.33H123.66L120.57 18.11H119.96ZM116.53 21.7V11.88H118.83V21.7ZM121.1 21.7 119.14 18.62 120.66 16.99 123.76 21.7ZM127.26 21.84Q126.1 21.84 125.27 21.38Q124.43 20.92 123.99 20.07Q123.54 19.22 123.54 18.04Q123.54 16.91 123.99 16.05Q124.43 15.19 125.25 14.72Q126.07 14.24 127.17 14.24Q127.95 14.24 128.6 14.48Q129.25 14.73 129.73 15.2Q130.21 15.68 130.47 16.38Q130.73 17.08 130.73 18V18.58H124.36V17.23H129.63L128.56 17.55Q128.56 17.04 128.4 16.67Q128.25 16.3 127.95 16.1Q127.64 15.9 127.19 15.9Q126.74 15.9 126.43 16.11Q126.12 16.31 125.96 16.66Q125.8 17.02 125.8 17.51V18.47Q125.8 19.04 125.99 19.42Q126.18 19.8 126.51 19.98Q126.85 20.17 127.3 20.17Q127.61 20.17 127.86 20.08Q128.11 20 128.3 19.83Q128.48 19.66 128.57 19.41L130.62 19.75Q130.44 20.38 129.99 20.85Q129.53 21.32 128.84 21.58Q128.15 21.84 127.26 21.84ZM133.16 21.84Q132.63 21.84 132.27 21.49Q131.91 21.13 131.91 20.61Q131.91 20.09 132.27 19.73Q132.63 19.38 133.16 19.38Q133.68 19.38 134.04 19.73Q134.4 20.09 134.4 20.61Q134.4 21.13 134.04 21.49Q133.68 21.84 133.16 21.84ZM138.56 21.81Q137.75 21.81 137.07 21.38Q136.4 20.96 136 20.12Q135.61 19.27 135.61 18.02Q135.61 16.73 136.02 15.89Q136.43 15.05 137.1 14.64Q137.77 14.24 138.54 14.24Q139.13 14.24 139.55 14.44Q139.96 14.64 140.23 14.95Q140.5 15.26 140.63 15.6H140.68V11.88H142.98V21.7H140.71V20.5H140.63Q140.49 20.84 140.21 21.14Q139.94 21.43 139.53 21.62Q139.13 21.81 138.56 21.81ZM139.35 20.01Q139.78 20.01 140.09 19.76Q140.41 19.52 140.57 19.07Q140.73 18.62 140.73 18.02Q140.73 17.41 140.57 16.97Q140.41 16.52 140.1 16.28Q139.78 16.04 139.35 16.04Q138.9 16.04 138.6 16.28Q138.29 16.53 138.13 16.98Q137.97 17.42 137.97 18.02Q137.97 18.62 138.13 19.07Q138.29 19.52 138.6 19.76Q138.91 20.01 139.35 20.01ZM147.53 21.84Q146.38 21.84 145.54 21.38Q144.71 20.92 144.26 20.07Q143.82 19.22 143.82 18.04Q143.82 16.91 144.26 16.05Q144.71 15.19 145.53 14.72Q146.34 14.24 147.45 14.24Q148.23 14.24 148.88 14.48Q149.53 14.73 150 15.2Q150.48 15.68 150.74 16.38Q151.01 17.08 151.01 18V18.58H144.63V17.23H149.91L148.84 17.55Q148.84 17.04 148.68 16.67Q148.53 16.3 148.22 16.1Q147.92 15.9 147.47 15.9Q147.02 15.9 146.71 16.11Q146.4 16.31 146.24 16.66Q146.08 17.02 146.08 17.51V18.47Q146.08 19.04 146.27 19.42Q146.45 19.8 146.79 19.98Q147.13 20.17 147.57 20.17Q147.88 20.17 148.14 20.08Q148.39 20 148.57 19.83Q148.75 19.66 148.85 19.41L150.9 19.75Q150.72 20.38 150.26 20.85Q149.81 21.32 149.12 21.58Q148.43 21.84 147.53 21.84ZM153.63 21.7 150.97 14.33H153.39L154.49 17.93Q154.71 18.66 154.88 19.42Q155.04 20.17 155.22 21.02H154.8Q154.96 20.17 155.12 19.42Q155.29 18.67 155.5 17.93L156.58 14.33H158.98L156.3 21.7Z';
const _glyphs = <String, (String, double)>{
  'ONLINE': (
    'M4.04 20.9Q3.04 20.9 2.24 20.44Q1.45 19.97 0.99 19.09Q0.53 18.22 0.53 16.99Q0.53 15.75 0.99 14.87Q1.45 13.99 2.24 13.52Q3.04 13.06 4.04 13.06Q5.04 13.06 5.83 13.52Q6.62 13.99 7.08 14.87Q7.54 15.75 7.54 16.99Q7.54 18.22 7.08 19.1Q6.62 19.97 5.83 20.44Q5.04 20.9 4.04 20.9ZM4.04 19.68Q4.66 19.68 5.14 19.37Q5.62 19.06 5.89 18.46Q6.17 17.85 6.17 16.99Q6.17 16.11 5.89 15.51Q5.62 14.9 5.14 14.59Q4.66 14.29 4.04 14.29Q3.41 14.29 2.93 14.6Q2.45 14.91 2.18 15.51Q1.9 16.11 1.9 16.99Q1.9 17.85 2.18 18.45Q2.45 19.05 2.93 19.36Q3.41 19.68 4.04 19.68ZM9.39 20.8V13.16H10.93L13.58 17.37Q13.74 17.63 13.93 17.96Q14.11 18.29 14.31 18.7Q14.51 19.11 14.71 19.6H14.55Q14.52 19.17 14.49 18.72Q14.46 18.26 14.45 17.86Q14.43 17.45 14.43 17.17V13.16H15.82V20.8H14.27L11.89 17.01Q11.66 16.65 11.46 16.29Q11.26 15.94 11.03 15.49Q10.8 15.05 10.47 14.42H10.66Q10.7 14.97 10.72 15.47Q10.75 15.98 10.77 16.37Q10.78 16.76 10.78 17.01V20.8ZM17.91 20.8V13.16H19.28V19.65H22.65V20.8ZM25.77 13.16V20.8H24.4V13.16ZM27.85 20.8V13.16H29.4L32.04 17.37Q32.21 17.63 32.39 17.96Q32.58 18.29 32.78 18.7Q32.98 19.11 33.17 19.6H33.02Q32.98 19.17 32.95 18.72Q32.93 18.26 32.91 17.86Q32.9 17.45 32.9 17.17V13.16H34.29V20.8H32.74L30.35 17.01Q30.13 16.65 29.93 16.29Q29.73 15.94 29.5 15.49Q29.27 15.05 28.94 14.42H29.13Q29.16 14.97 29.19 15.47Q29.22 15.98 29.23 16.37Q29.25 16.76 29.25 17.01V20.8ZM36.38 20.8V13.16H41.34V14.31H37.75V16.37H41.07V17.51H37.75V19.65H41.36V20.8Z',
    42.52,
  ),
  'ISSUES': (
    'M2.14 13.16V20.8H0.77V13.16ZM6.91 20.92Q6.02 20.92 5.37 20.64Q4.71 20.37 4.34 19.84Q3.98 19.31 3.94 18.55H5.29Q5.33 18.95 5.54 19.22Q5.76 19.49 6.11 19.62Q6.47 19.75 6.9 19.75Q7.35 19.75 7.69 19.61Q8.04 19.47 8.24 19.22Q8.43 18.97 8.43 18.65Q8.43 18.35 8.26 18.15Q8.09 17.96 7.78 17.82Q7.47 17.69 7.05 17.59L6.18 17.36Q5.23 17.11 4.69 16.62Q4.15 16.12 4.15 15.31Q4.15 14.63 4.52 14.13Q4.88 13.62 5.51 13.34Q6.14 13.06 6.94 13.06Q7.76 13.06 8.37 13.34Q8.99 13.62 9.33 14.12Q9.68 14.61 9.7 15.25H8.37Q8.32 14.76 7.93 14.49Q7.54 14.22 6.92 14.22Q6.49 14.22 6.18 14.35Q5.87 14.48 5.7 14.71Q5.54 14.94 5.54 15.23Q5.54 15.55 5.74 15.75Q5.93 15.96 6.23 16.08Q6.53 16.2 6.84 16.28L7.55 16.46Q7.98 16.56 8.38 16.73Q8.78 16.91 9.1 17.16Q9.42 17.42 9.61 17.79Q9.8 18.16 9.8 18.66Q9.8 19.33 9.46 19.84Q9.11 20.35 8.47 20.63Q7.82 20.92 6.91 20.92ZM14.29 20.92Q13.4 20.92 12.75 20.64Q12.09 20.37 11.72 19.84Q11.36 19.31 11.32 18.55H12.67Q12.71 18.95 12.92 19.22Q13.14 19.49 13.49 19.62Q13.85 19.75 14.28 19.75Q14.73 19.75 15.07 19.61Q15.42 19.47 15.61 19.22Q15.81 18.97 15.81 18.65Q15.81 18.35 15.64 18.15Q15.46 17.96 15.15 17.82Q14.84 17.69 14.43 17.59L13.56 17.36Q12.61 17.11 12.07 16.62Q11.53 16.12 11.53 15.31Q11.53 14.63 11.9 14.13Q12.26 13.62 12.89 13.34Q13.52 13.06 14.32 13.06Q15.14 13.06 15.75 13.34Q16.37 13.62 16.71 14.12Q17.06 14.61 17.07 15.25H15.75Q15.7 14.76 15.31 14.49Q14.92 14.22 14.3 14.22Q13.87 14.22 13.56 14.35Q13.25 14.48 13.08 14.71Q12.92 14.94 12.92 15.23Q12.92 15.55 13.11 15.75Q13.31 15.96 13.61 16.08Q13.91 16.2 14.22 16.28L14.93 16.46Q15.36 16.56 15.76 16.73Q16.16 16.91 16.48 17.16Q16.8 17.42 16.99 17.79Q17.18 18.16 17.18 18.66Q17.18 19.33 16.84 19.84Q16.49 20.35 15.85 20.63Q15.2 20.92 14.29 20.92ZM22.08 20.91Q21.15 20.91 20.45 20.56Q19.75 20.21 19.37 19.59Q18.98 18.96 18.98 18.15V13.16H20.35V18.04Q20.35 18.52 20.57 18.89Q20.78 19.26 21.17 19.47Q21.55 19.69 22.08 19.69Q22.61 19.69 23 19.47Q23.38 19.26 23.6 18.89Q23.81 18.52 23.81 18.04V13.16H25.18V18.15Q25.18 18.96 24.79 19.59Q24.4 20.21 23.71 20.56Q23.01 20.91 22.08 20.91ZM27.26 20.8V13.16H32.22V14.31H28.63V16.37H31.96V17.51H28.63V19.65H32.24V20.8ZM36.85 20.92Q35.96 20.92 35.31 20.64Q34.65 20.37 34.29 19.84Q33.92 19.31 33.89 18.55H35.24Q35.27 18.95 35.49 19.22Q35.7 19.49 36.06 19.62Q36.41 19.75 36.84 19.75Q37.29 19.75 37.64 19.61Q37.98 19.47 38.18 19.22Q38.37 18.97 38.37 18.65Q38.37 18.35 38.2 18.15Q38.03 17.96 37.72 17.82Q37.41 17.69 36.99 17.59L36.12 17.36Q35.17 17.11 34.63 16.62Q34.09 16.12 34.09 15.31Q34.09 14.63 34.46 14.13Q34.83 13.62 35.46 13.34Q36.09 13.06 36.89 13.06Q37.7 13.06 38.32 13.34Q38.93 13.62 39.28 14.12Q39.62 14.61 39.64 15.25H38.31Q38.26 14.76 37.87 14.49Q37.48 14.22 36.87 14.22Q36.44 14.22 36.12 14.35Q35.81 14.48 35.65 14.71Q35.48 14.94 35.48 15.23Q35.48 15.55 35.68 15.75Q35.87 15.96 36.17 16.08Q36.48 16.2 36.78 16.28L37.5 16.46Q37.92 16.56 38.32 16.73Q38.72 16.91 39.04 17.16Q39.36 17.42 39.55 17.79Q39.74 18.16 39.74 18.66Q39.74 19.33 39.4 19.84Q39.06 20.35 38.41 20.63Q37.76 20.92 36.85 20.92Z',
    40.78,
  ),
  'OFFLINE': (
    'M4.04 20.9Q3.04 20.9 2.24 20.44Q1.45 19.97 0.99 19.09Q0.53 18.22 0.53 16.99Q0.53 15.75 0.99 14.87Q1.45 13.99 2.24 13.52Q3.04 13.06 4.04 13.06Q5.04 13.06 5.83 13.52Q6.62 13.99 7.08 14.87Q7.54 15.75 7.54 16.99Q7.54 18.22 7.08 19.1Q6.62 19.97 5.83 20.44Q5.04 20.9 4.04 20.9ZM4.04 19.68Q4.66 19.68 5.14 19.37Q5.62 19.06 5.89 18.46Q6.17 17.85 6.17 16.99Q6.17 16.11 5.89 15.51Q5.62 14.9 5.14 14.59Q4.66 14.29 4.04 14.29Q3.41 14.29 2.93 14.6Q2.45 14.91 2.18 15.51Q1.9 16.11 1.9 16.99Q1.9 17.85 2.18 18.45Q2.45 19.05 2.93 19.36Q3.41 19.68 4.04 19.68ZM9.39 20.8V13.16H14.28V14.31H10.76V16.61H13.94V17.75H10.76V20.8ZM16.11 20.8V13.16H21V14.31H17.48V16.61H20.66V17.75H17.48V20.8ZM22.83 20.8V13.16H24.2V19.65H27.58V20.8ZM30.69 13.16V20.8H29.32V13.16ZM32.78 20.8V13.16H34.32L36.97 17.37Q37.13 17.63 37.32 17.96Q37.5 18.29 37.7 18.7Q37.9 19.11 38.1 19.6H37.94Q37.9 19.17 37.88 18.72Q37.85 18.26 37.84 17.86Q37.82 17.45 37.82 17.17V13.16H39.21V20.8H37.66L35.28 17.01Q35.05 16.65 34.85 16.29Q34.65 15.94 34.42 15.49Q34.19 15.05 33.86 14.42H34.05Q34.08 14.97 34.11 15.47Q34.14 15.98 34.16 16.37Q34.17 16.76 34.17 17.01V20.8ZM41.3 20.8V13.16H46.26V14.31H42.67V16.37H46V17.51H42.67V19.65H46.28V20.8Z',
    47.44,
  ),
  'v': (
    'M2.58 21 0.29 15H1.35L2.63 18.56Q2.83 19.11 2.97 19.66Q3.12 20.21 3.27 20.73H2.92Q3.07 20.21 3.21 19.66Q3.36 19.11 3.56 18.56L4.83 15H5.89L3.6 21Z',
    6.18,
  ),
  '0': (
    'M3.47 21.11Q2.58 21.11 1.95 20.62Q1.32 20.14 0.99 19.22Q0.66 18.31 0.66 17Q0.66 15.7 0.99 14.79Q1.33 13.87 1.96 13.38Q2.58 12.89 3.47 12.89Q4.36 12.89 4.99 13.38Q5.62 13.87 5.95 14.79Q6.28 15.7 6.28 17Q6.28 18.3 5.95 19.22Q5.62 20.14 5 20.62Q4.37 21.11 3.47 21.11ZM3.47 20.22Q4.06 20.22 4.46 19.83Q4.87 19.45 5.09 18.74Q5.3 18.02 5.3 17Q5.3 15.98 5.09 15.26Q4.87 14.54 4.46 14.16Q4.06 13.78 3.47 13.78Q2.88 13.78 2.48 14.16Q2.07 14.54 1.85 15.26Q1.64 15.98 1.64 17Q1.64 18.02 1.85 18.74Q2.07 19.45 2.48 19.83Q2.88 20.22 3.47 20.22Z',
    6.94,
  ),
  '1': ('M3.51 13V21H2.5V13.94H2.45L0.52 15.38V14.28L2.26 13Z', 4.47),
  '2': (
    'M0.83 21V20.26L3.49 17.38Q3.93 16.9 4.23 16.53Q4.52 16.17 4.67 15.84Q4.82 15.51 4.82 15.13Q4.82 14.72 4.62 14.41Q4.43 14.1 4.09 13.94Q3.75 13.78 3.32 13.78Q2.86 13.78 2.53 13.96Q2.19 14.15 2.01 14.48Q1.83 14.82 1.83 15.27H0.85Q0.85 14.56 1.18 14.02Q1.5 13.49 2.07 13.19Q2.63 12.89 3.35 12.89Q4.06 12.89 4.61 13.19Q5.16 13.49 5.48 13.99Q5.79 14.5 5.79 15.12Q5.79 15.56 5.63 15.97Q5.48 16.38 5.09 16.9Q4.69 17.42 3.99 18.17L2.23 20.04V20.1H5.92V21Z',
    6.71,
  ),
  '3': (
    'M3.41 21.11Q2.63 21.11 2.02 20.84Q1.41 20.57 1.06 20.09Q0.7 19.61 0.67 18.98H1.7Q1.73 19.36 1.96 19.64Q2.19 19.92 2.56 20.06Q2.94 20.21 3.39 20.21Q3.9 20.21 4.29 20.04Q4.68 19.86 4.9 19.54Q5.13 19.23 5.13 18.81Q5.13 18.38 4.91 18.05Q4.69 17.72 4.28 17.53Q3.87 17.34 3.27 17.34H2.62V16.46H3.27Q3.74 16.46 4.1 16.29Q4.45 16.12 4.65 15.81Q4.85 15.51 4.85 15.09Q4.85 14.69 4.68 14.4Q4.5 14.1 4.18 13.94Q3.86 13.78 3.42 13.78Q3.01 13.78 2.66 13.92Q2.3 14.07 2.07 14.35Q1.84 14.62 1.83 15.01H0.84Q0.86 14.38 1.22 13.9Q1.57 13.43 2.16 13.16Q2.74 12.89 3.44 12.89Q4.19 12.89 4.73 13.19Q5.27 13.49 5.56 13.98Q5.85 14.47 5.85 15.04Q5.85 15.71 5.49 16.19Q5.13 16.66 4.52 16.84V16.91Q5.03 16.99 5.4 17.25Q5.76 17.51 5.95 17.92Q6.14 18.32 6.14 18.82Q6.14 19.48 5.78 20Q5.43 20.51 4.81 20.81Q4.19 21.11 3.41 21.11Z',
    6.79,
  ),
  '4': (
    'M0.64 19.37V18.54L4.15 13H4.76V14.28H4.35L1.73 18.41V18.48H6.47V19.37ZM4.41 21V19.13L4.42 18.73V13H5.39V21Z',
    7.11,
  ),
  '5': (
    'M3.2 21.11Q2.5 21.11 1.94 20.83Q1.38 20.55 1.05 20.07Q0.71 19.59 0.69 18.98H1.68Q1.71 19.33 1.92 19.61Q2.13 19.89 2.46 20.05Q2.8 20.21 3.2 20.21Q3.68 20.21 4.06 19.98Q4.44 19.76 4.66 19.36Q4.87 18.96 4.87 18.46Q4.87 17.94 4.65 17.54Q4.42 17.13 4.03 16.89Q3.64 16.66 3.14 16.66Q2.77 16.66 2.38 16.78Q2 16.9 1.77 17.08L0.81 16.96L1.28 13H5.49V13.89H2.14L1.87 16.23H1.91Q2.16 16.03 2.54 15.89Q2.91 15.76 3.32 15.76Q3.87 15.76 4.34 15.96Q4.8 16.16 5.15 16.52Q5.49 16.89 5.68 17.37Q5.87 17.86 5.87 18.44Q5.87 19.21 5.52 19.81Q5.18 20.41 4.58 20.76Q3.97 21.11 3.2 21.11Z',
    6.53,
  ),
  '6': (
    'M3.47 21.11Q2.97 21.11 2.47 20.92Q1.97 20.74 1.56 20.31Q1.15 19.88 0.9 19.15Q0.66 18.41 0.66 17.3Q0.66 16.25 0.86 15.43Q1.06 14.61 1.44 14.04Q1.83 13.48 2.37 13.18Q2.91 12.89 3.59 12.89Q4.26 12.89 4.8 13.16Q5.33 13.43 5.67 13.9Q6 14.38 6.1 15.01H5.1Q4.97 14.49 4.59 14.14Q4.22 13.79 3.59 13.79Q2.98 13.79 2.54 14.15Q2.09 14.51 1.86 15.19Q1.62 15.87 1.62 16.83H1.69Q1.9 16.5 2.2 16.26Q2.5 16.02 2.87 15.89Q3.24 15.77 3.66 15.77Q4.35 15.77 4.91 16.11Q5.48 16.45 5.82 17.04Q6.17 17.64 6.17 18.42Q6.17 19.16 5.83 19.77Q5.5 20.38 4.89 20.74Q4.29 21.11 3.47 21.11ZM3.47 20.21Q3.95 20.21 4.34 19.97Q4.73 19.73 4.95 19.32Q5.18 18.92 5.18 18.42Q5.18 17.93 4.96 17.53Q4.74 17.13 4.36 16.89Q3.98 16.65 3.5 16.65Q3.13 16.65 2.82 16.8Q2.5 16.94 2.27 17.19Q2.03 17.44 1.9 17.76Q1.77 18.08 1.77 18.43Q1.77 18.9 1.99 19.31Q2.21 19.71 2.59 19.96Q2.98 20.21 3.47 20.21Z',
    6.82,
  ),
  '7': ('M1.07 21 4.63 13.96V13.89H0.53V13H5.7V13.95L2.15 21Z', 6.23),
  '8': (
    'M3.4 21.11Q2.59 21.11 1.97 20.82Q1.35 20.53 1 20.03Q0.66 19.52 0.66 18.87Q0.66 18.37 0.86 17.94Q1.06 17.5 1.42 17.21Q1.77 16.92 2.22 16.84V16.8Q1.63 16.65 1.29 16.15Q0.95 15.65 0.95 15.02Q0.95 14.4 1.26 13.92Q1.58 13.44 2.13 13.17Q2.69 12.89 3.4 12.89Q4.1 12.89 4.66 13.17Q5.21 13.44 5.53 13.92Q5.85 14.4 5.85 15.02Q5.85 15.65 5.5 16.15Q5.16 16.65 4.59 16.8V16.84Q5.02 16.92 5.38 17.21Q5.73 17.5 5.94 17.94Q6.15 18.37 6.15 18.87Q6.15 19.52 5.8 20.03Q5.45 20.53 4.83 20.82Q4.21 21.11 3.4 21.11ZM3.4 20.22Q3.93 20.22 4.32 20.05Q4.71 19.87 4.92 19.56Q5.13 19.24 5.13 18.82Q5.13 18.37 4.9 18.03Q4.68 17.69 4.29 17.5Q3.89 17.3 3.4 17.3Q2.9 17.3 2.5 17.5Q2.11 17.69 1.89 18.03Q1.66 18.37 1.66 18.82Q1.66 19.24 1.87 19.56Q2.08 19.87 2.47 20.05Q2.86 20.22 3.4 20.22ZM3.4 16.45Q3.82 16.45 4.15 16.28Q4.48 16.11 4.67 15.8Q4.86 15.49 4.86 15.09Q4.86 14.69 4.68 14.39Q4.5 14.1 4.17 13.93Q3.83 13.77 3.4 13.77Q2.96 13.77 2.63 13.93Q2.3 14.1 2.12 14.39Q1.93 14.69 1.93 15.09Q1.93 15.49 2.12 15.8Q2.3 16.11 2.64 16.28Q2.97 16.45 3.4 16.45Z',
    6.81,
  ),
  '9': (
    'M3.24 21.11Q2.56 21.11 2.02 20.84Q1.49 20.57 1.15 20.09Q0.82 19.6 0.72 18.96H1.73Q1.85 19.5 2.23 19.85Q2.6 20.21 3.24 20.21Q3.85 20.21 4.29 19.85Q4.73 19.49 4.97 18.8Q5.21 18.12 5.21 17.15H5.15Q4.93 17.48 4.63 17.72Q4.33 17.96 3.96 18.09Q3.59 18.22 3.17 18.22Q2.49 18.22 1.91 17.88Q1.34 17.54 1 16.94Q0.66 16.34 0.66 15.58Q0.66 14.83 0.99 14.21Q1.33 13.6 1.94 13.24Q2.55 12.87 3.37 12.89Q3.87 12.9 4.36 13.08Q4.86 13.27 5.26 13.69Q5.67 14.11 5.92 14.84Q6.17 15.58 6.17 16.68Q6.17 17.75 5.96 18.57Q5.76 19.39 5.38 19.96Q5 20.52 4.46 20.81Q3.92 21.11 3.24 21.11ZM3.32 17.33Q3.69 17.33 4.01 17.19Q4.32 17.04 4.56 16.79Q4.8 16.54 4.93 16.22Q5.06 15.9 5.06 15.55Q5.06 15.09 4.84 14.69Q4.62 14.29 4.24 14.04Q3.85 13.79 3.36 13.79Q2.87 13.79 2.49 14.03Q2.11 14.26 1.88 14.67Q1.65 15.08 1.65 15.57Q1.65 16.06 1.87 16.46Q2.09 16.86 2.47 17.1Q2.84 17.33 3.32 17.33Z',
    6.82,
  ),
  '.': (
    'M1.58 21.07Q1.28 21.07 1.07 20.86Q0.86 20.65 0.86 20.34Q0.86 20.04 1.07 19.83Q1.28 19.62 1.58 19.62Q1.89 19.62 2.1 19.83Q2.31 20.04 2.31 20.34Q2.31 20.65 2.1 20.86Q1.89 21.07 1.58 21.07Z',
    3.17,
  ),
};

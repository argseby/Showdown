// The badge "Powered by kiunke.dev" with a tag: the version of an app, or what is wrong
// with it. That an app works is not worth a word.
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

/// What can be wrong with an app.
enum _State {
  degraded(
    'Issues',
    (Color(0xff8a5200), Color(0xfffdf0d9)),
    (Color(0xfff2b544), Color(0xff3a2c10)),
  ),
  down(
    'Offline',
    (Color(0xffc8281e), Color(0xfffde8e6)),
    (Color(0xffff7f76), Color(0xff40201d)),
  );

  const _State(this.label, this.light, this.dark);
  final String label;

  /// The colours of the word and of its tag.
  final (Color, Color) light;
  final (Color, Color) dark;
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
    final dim = dark ? const Color(0xffa3a3a3) : const Color(0xff6b6b6b);
    parts.add((_outline(_powered), dim));
    parts.add((_outline(_name), ink));
    if (state == null && version.isEmpty) return;

    final (color, behind) = state == null
        ? (dim, dark ? const Color(0xff2a2a2a) : const Color(0xfff1f1ef))
        : dark
        ? state.dark
        : state.light;
    const left = _plainWidth + 1;
    var x = left + 6;
    for (final name
        in state == null
            ? 'v$version'.split('')
            : [state.label.toUpperCase()]) {
      final (outline, advance) = _glyphs[name]!;
      parts.add((_outline(outline).shift(Offset(x, 0)), color));
      x += advance;
    }
    final size = (x + 6 - left).roundToDouble();
    tagColor = behind;
    tag = Rect.fromLTWH(left, 8, size, 18);
    width = left + size + 4;
  }

  final bool dark;
  final parts = <(Path, Color)>[];
  double width = _plainWidth;
  Rect? tag;
  Color tagColor = const Color(0xfff1f1ef);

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
      4.5,
      drawing.width - .5,
      _height - 4.5,
      const Radius.circular(7),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = dark ? const Color(0xff2b2b2b) : const Color(0xffe6e6e3);
    canvas.drawRRect(
      box,
      Paint()..color = dark ? const Color(0xff171717) : const Color(0xffffffff),
    );
    if (focused) {
      line
        ..color = drawing.ink
        ..strokeWidth = 2;
    }
    canvas.drawRRect(box, line);
    if (drawing.tag case final tag?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(tag, const Radius.circular(4)),
        Paint()..color = drawing.tagColor,
      );
    }
    for (final (path, color) in drawing.parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => true;
}

/// The badge itself is 26 high, in the middle of it.
const _height = 34.0;
const _plainWidth = 161.0;
const _powered =
    'M8 21.7V12.24H11.24Q12.34 12.24 13.06 12.65Q13.77 13.05 14.12 13.73Q14.46 14.41 14.46 15.25Q14.46 16.1 14.12 16.78Q13.77 17.47 13.06 17.87Q12.35 18.28 11.25 18.28H8.95V17.22H11.19Q11.94 17.22 12.4 16.96Q12.85 16.7 13.06 16.26Q13.26 15.81 13.26 15.25Q13.26 14.69 13.06 14.25Q12.85 13.81 12.39 13.56Q11.93 13.3 11.18 13.3H9.21V21.7ZM18.85 21.85Q17.89 21.85 17.16 21.4Q16.44 20.94 16.03 20.11Q15.62 19.29 15.62 18.2Q15.62 17.09 16.03 16.26Q16.44 15.43 17.16 14.97Q17.89 14.51 18.85 14.51Q19.83 14.51 20.56 14.97Q21.29 15.43 21.69 16.26Q22.1 17.09 22.1 18.2Q22.1 19.29 21.69 20.11Q21.29 20.94 20.56 21.4Q19.83 21.85 18.85 21.85ZM18.85 20.83Q19.57 20.83 20.03 20.46Q20.5 20.09 20.72 19.49Q20.94 18.89 20.94 18.2Q20.94 17.49 20.72 16.89Q20.5 16.28 20.03 15.91Q19.57 15.54 18.85 15.54Q18.14 15.54 17.69 15.91Q17.23 16.28 17.01 16.88Q16.78 17.49 16.78 18.2Q16.78 18.89 17.01 19.49Q17.23 20.09 17.69 20.46Q18.14 20.83 18.85 20.83ZM24.99 21.7 22.84 14.6H24.05L24.91 17.7Q25.09 18.34 25.29 19.14Q25.5 19.94 25.69 20.96H25.5Q25.69 19.99 25.88 19.18Q26.08 18.37 26.27 17.7L27.12 14.6H28.33L29.17 17.7Q29.35 18.35 29.54 19.16Q29.74 19.96 29.93 20.96H29.72Q29.93 19.97 30.13 19.17Q30.33 18.37 30.51 17.7L31.37 14.6H32.59L30.44 21.7H29.3L28.38 18.49Q28.24 18 28.11 17.49Q27.97 16.98 27.85 16.45Q27.72 15.92 27.59 15.37H27.84Q27.71 15.91 27.58 16.45Q27.45 16.98 27.32 17.5Q27.19 18.01 27.05 18.49L26.13 21.7ZM36.65 21.85Q35.62 21.85 34.88 21.4Q34.13 20.94 33.73 20.12Q33.33 19.3 33.33 18.21Q33.33 17.12 33.72 16.29Q34.11 15.45 34.83 14.98Q35.55 14.51 36.52 14.51Q37.08 14.51 37.63 14.7Q38.18 14.89 38.63 15.3Q39.08 15.72 39.34 16.4Q39.61 17.08 39.61 18.06V18.54H34.1V17.57H39L38.46 17.93Q38.46 17.23 38.24 16.69Q38.02 16.15 37.59 15.84Q37.16 15.53 36.52 15.53Q35.88 15.53 35.42 15.84Q34.96 16.16 34.72 16.66Q34.48 17.17 34.48 17.75V18.39Q34.48 19.17 34.76 19.72Q35.03 20.27 35.52 20.55Q36.01 20.84 36.66 20.84Q37.08 20.84 37.42 20.72Q37.76 20.6 38.01 20.35Q38.26 20.11 38.39 19.74L39.5 20.05Q39.33 20.58 38.94 20.99Q38.54 21.4 37.96 21.62Q37.38 21.85 36.65 21.85ZM41.12 21.7V14.6H42.22V15.7H42.3Q42.5 15.16 43 14.83Q43.51 14.5 44.14 14.5Q44.27 14.5 44.44 14.51Q44.62 14.51 44.72 14.52V15.67Q44.67 15.66 44.46 15.63Q44.26 15.61 44.03 15.61Q43.52 15.61 43.12 15.82Q42.72 16.03 42.49 16.4Q42.26 16.77 42.26 17.26V21.7ZM48.65 21.85Q47.62 21.85 46.88 21.4Q46.13 20.94 45.73 20.12Q45.32 19.3 45.32 18.21Q45.32 17.12 45.72 16.29Q46.11 15.45 46.83 14.98Q47.55 14.51 48.52 14.51Q49.08 14.51 49.63 14.7Q50.18 14.89 50.63 15.3Q51.08 15.72 51.34 16.4Q51.61 17.08 51.61 18.06V18.54H46.1V17.57H50.99L50.46 17.93Q50.46 17.23 50.24 16.69Q50.02 16.15 49.59 15.84Q49.16 15.53 48.52 15.53Q47.88 15.53 47.42 15.84Q46.96 16.16 46.72 16.66Q46.48 17.17 46.48 17.75V18.39Q46.48 19.17 46.75 19.72Q47.03 20.27 47.52 20.55Q48.01 20.84 48.66 20.84Q49.08 20.84 49.42 20.72Q49.76 20.6 50.01 20.35Q50.26 20.11 50.39 19.74L51.49 20.05Q51.33 20.58 50.94 20.99Q50.54 21.4 49.96 21.62Q49.38 21.85 48.65 21.85ZM55.78 21.85Q54.89 21.85 54.21 21.4Q53.54 20.95 53.15 20.13Q52.77 19.3 52.77 18.17Q52.77 17.05 53.16 16.23Q53.54 15.4 54.22 14.96Q54.9 14.51 55.78 14.51Q56.47 14.51 56.88 14.74Q57.29 14.97 57.51 15.26Q57.72 15.55 57.84 15.74H57.93V12.24H59.07V21.7H57.97V20.6H57.84Q57.72 20.8 57.5 21.09Q57.27 21.39 56.86 21.62Q56.45 21.85 55.78 21.85ZM55.95 20.83Q56.59 20.83 57.04 20.49Q57.48 20.15 57.71 19.55Q57.94 18.95 57.94 18.16Q57.94 17.37 57.72 16.78Q57.49 16.2 57.05 15.87Q56.6 15.54 55.95 15.54Q55.27 15.54 54.83 15.89Q54.38 16.23 54.16 16.83Q53.93 17.42 53.93 18.16Q53.93 18.9 54.16 19.51Q54.39 20.11 54.84 20.47Q55.29 20.83 55.95 20.83ZM67.77 21.85Q67.09 21.85 66.68 21.62Q66.27 21.39 66.05 21.09Q65.82 20.8 65.7 20.6H65.58V21.7H64.47V12.24H65.61V15.74H65.7Q65.82 15.55 66.04 15.26Q66.26 14.97 66.66 14.74Q67.07 14.51 67.76 14.51Q68.65 14.51 69.33 14.96Q70 15.4 70.39 16.23Q70.77 17.05 70.77 18.17Q70.77 19.3 70.39 20.13Q70.01 20.95 69.33 21.4Q68.66 21.85 67.77 21.85ZM67.6 20.83Q68.26 20.83 68.71 20.47Q69.16 20.11 69.38 19.51Q69.61 18.9 69.61 18.16Q69.61 17.42 69.39 16.83Q69.16 16.23 68.72 15.89Q68.27 15.54 67.6 15.54Q66.94 15.54 66.5 15.87Q66.05 16.2 65.83 16.78Q65.6 17.37 65.6 18.16Q65.6 18.95 65.83 19.55Q66.06 20.15 66.51 20.49Q66.95 20.83 67.6 20.83ZM71.93 24.27 72.23 23.28 72.35 23.31Q72.7 23.4 72.98 23.36Q73.27 23.32 73.5 23.08Q73.72 22.84 73.9 22.33L74.1 21.74L71.39 14.6H72.64L74.15 18.81Q74.39 19.47 74.56 20.12Q74.72 20.77 74.9 21.38H74.49Q74.67 20.77 74.84 20.12Q75.01 19.47 75.24 18.81L76.76 14.6H78.01L74.89 22.76Q74.68 23.32 74.37 23.69Q74.07 24.05 73.67 24.23Q73.27 24.4 72.77 24.4Q72.47 24.4 72.25 24.36Q72.02 24.32 71.93 24.27Z';
const _name =
    'M85.08 19.74V16.99H85.41L87.52 14.33H90.14L87.05 18.11H86.45ZM83.01 21.7V11.88H85.31V21.7ZM87.59 21.7 85.63 18.62 87.14 16.99 90.25 21.7ZM90.61 21.7V14.33H92.91V21.7ZM91.76 13.47Q91.27 13.47 90.92 13.14Q90.57 12.82 90.57 12.36Q90.57 11.89 90.92 11.57Q91.27 11.25 91.76 11.25Q92.25 11.25 92.6 11.57Q92.95 11.89 92.95 12.36Q92.95 12.82 92.6 13.14Q92.25 13.47 91.76 13.47ZM96.59 21.79Q95.82 21.79 95.24 21.45Q94.67 21.1 94.35 20.48Q94.04 19.85 94.04 19.02V14.33H96.34V18.58Q96.34 19.2 96.65 19.55Q96.97 19.9 97.54 19.9Q97.91 19.9 98.2 19.74Q98.48 19.58 98.63 19.27Q98.79 18.96 98.79 18.54V14.33H101.09V21.7H98.93L98.89 19.84H98.99Q98.71 20.72 98.14 21.26Q97.56 21.79 96.59 21.79ZM104.51 17.49V21.7H102.21V14.33H104.37L104.42 16.19H104.32Q104.59 15.31 105.17 14.77Q105.74 14.24 106.72 14.24Q107.49 14.24 108.06 14.58Q108.64 14.93 108.95 15.55Q109.27 16.17 109.27 17.01V21.7H106.97V17.45Q106.97 16.83 106.65 16.48Q106.33 16.13 105.77 16.13Q105.4 16.13 105.11 16.29Q104.83 16.45 104.67 16.76Q104.51 17.06 104.51 17.49ZM112.46 19.74V16.99H112.79L114.9 14.33H117.52L114.43 18.11H113.82ZM110.39 21.7V11.88H112.69V21.7ZM114.96 21.7 113 18.62 114.52 16.99 117.62 21.7ZM121.12 21.84Q119.96 21.84 119.13 21.38Q118.29 20.92 117.85 20.07Q117.4 19.22 117.4 18.04Q117.4 16.91 117.85 16.05Q118.29 15.19 119.11 14.72Q119.93 14.24 121.03 14.24Q121.81 14.24 122.46 14.48Q123.11 14.73 123.59 15.2Q124.07 15.68 124.33 16.38Q124.59 17.08 124.59 18V18.58H118.22V17.23H123.49L122.42 17.55Q122.42 17.04 122.26 16.67Q122.11 16.3 121.81 16.1Q121.5 15.9 121.05 15.9Q120.6 15.9 120.29 16.11Q119.98 16.31 119.82 16.66Q119.66 17.02 119.66 17.51V18.47Q119.66 19.04 119.85 19.42Q120.04 19.8 120.37 19.98Q120.71 20.17 121.16 20.17Q121.47 20.17 121.72 20.08Q121.97 20 122.16 19.83Q122.34 19.66 122.43 19.41L124.48 19.75Q124.3 20.38 123.85 20.85Q123.39 21.32 122.7 21.58Q122.01 21.84 121.12 21.84ZM127.02 21.84Q126.49 21.84 126.13 21.49Q125.77 21.13 125.77 20.61Q125.77 20.09 126.13 19.73Q126.49 19.38 127.02 19.38Q127.54 19.38 127.9 19.73Q128.26 20.09 128.26 20.61Q128.26 21.13 127.9 21.49Q127.54 21.84 127.02 21.84ZM132.42 21.81Q131.61 21.81 130.93 21.38Q130.26 20.96 129.86 20.12Q129.47 19.27 129.47 18.02Q129.47 16.73 129.88 15.89Q130.29 15.05 130.96 14.64Q131.63 14.24 132.4 14.24Q132.99 14.24 133.41 14.44Q133.82 14.64 134.09 14.95Q134.36 15.26 134.49 15.6H134.54V11.88H136.84V21.7H134.57V20.5H134.49Q134.35 20.84 134.07 21.14Q133.8 21.43 133.39 21.62Q132.99 21.81 132.42 21.81ZM133.21 20.01Q133.64 20.01 133.95 19.76Q134.27 19.52 134.43 19.07Q134.59 18.62 134.59 18.02Q134.59 17.41 134.43 16.97Q134.27 16.52 133.96 16.28Q133.64 16.04 133.21 16.04Q132.76 16.04 132.46 16.28Q132.15 16.53 131.99 16.98Q131.83 17.42 131.83 18.02Q131.83 18.62 131.99 19.07Q132.15 19.52 132.46 19.76Q132.77 20.01 133.21 20.01ZM141.39 21.84Q140.24 21.84 139.4 21.38Q138.57 20.92 138.12 20.07Q137.68 19.22 137.68 18.04Q137.68 16.91 138.12 16.05Q138.57 15.19 139.39 14.72Q140.2 14.24 141.31 14.24Q142.09 14.24 142.74 14.48Q143.39 14.73 143.86 15.2Q144.34 15.68 144.6 16.38Q144.87 17.08 144.87 18V18.58H138.49V17.23H143.77L142.7 17.55Q142.7 17.04 142.54 16.67Q142.39 16.3 142.08 16.1Q141.78 15.9 141.33 15.9Q140.88 15.9 140.57 16.11Q140.26 16.31 140.1 16.66Q139.94 17.02 139.94 17.51V18.47Q139.94 19.04 140.13 19.42Q140.31 19.8 140.65 19.98Q140.99 20.17 141.43 20.17Q141.74 20.17 142 20.08Q142.25 20 142.43 19.83Q142.61 19.66 142.71 19.41L144.76 19.75Q144.58 20.38 144.12 20.85Q143.67 21.32 142.98 21.58Q142.29 21.84 141.39 21.84ZM147.49 21.7 144.83 14.33H147.25L148.35 17.93Q148.57 18.66 148.74 19.42Q148.9 20.17 149.08 21.02H148.66Q148.82 20.17 148.98 19.42Q149.15 18.67 149.36 17.93L150.44 14.33H152.84L150.16 21.7Z';
const _glyphs = <String, (String, double)>{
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

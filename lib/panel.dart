import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'fonts.dart';
import 'models.dart';
import 'raster.dart';

/// Panel s jezdicim textem. Vyplni cely prostor, ktery dostane.
class SignPanel extends StatefulWidget {
  final SignConfig config;
  final bool paused;

  /// Nehybna miniatura: text zacina hned od leveho okraje.
  final bool still;

  const SignPanel({super.key, required this.config, this.paused = false, this.still = false});

  @override
  State<SignPanel> createState() => _SignPanelState();
}

/// Casove udaje sdilene s malirem.
class _Clock extends ChangeNotifier {
  double pos = 0; // ujeta vzdalenost v bodech (rezim jizda)
  double time = 0; // cas behu bez pauz (rezim stridani)
  double wall = 0; // cas vcetne pauz (blikani, duha)
  void tick() => notifyListeners();
}

class _SignPanelState extends State<SignPanel> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _Clock _clock = _Clock();
  Duration _last = Duration.zero;
  SignBitmaps? _bitmaps;
  List<String> _messages = const [];
  String _prefix = '';
  int _gen = 0;
  Timer? _tokenTimer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.still) {
      final c = widget.config;
      _clock.pos = c.isDots ? math.max(3, c.rows ~/ 2).toDouble() : 9.6;
      _clock.time = 1;
    } else {
      _ticker.start();
    }
    _refreshText(force: true);
    _setupTokenTimer();
  }

  void _setupTokenTimer() {
    _tokenTimer?.cancel();
    if (widget.config.usesTokens) {
      _tokenTimer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshText());
    }
  }

  void _onTick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.5) return;
    _clock.wall += dt;
    if (!widget.paused) {
      _clock.pos += dt * widget.config.speed;
      _clock.time += dt;
    }
    _clock.tick();
  }

  void _refreshText({bool force = false}) {
    final now = DateTime.now();
    final msgs = widget.config.messagesAt(now);
    final pre = widget.config.prefixAt(now);
    if (!force && pre == _prefix && _sameList(msgs, _messages)) return;
    _messages = msgs;
    _prefix = pre;
    _rasterize();
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(SignPanel old) {
    super.didUpdateWidget(old);
    final a = old.config, b = widget.config;
    final textChanged = a.text != b.text || a.prefix != b.prefix || a.upper != b.upper;
    if (textChanged || a.font != b.font || a.rows != b.rows || a.spacing != b.spacing) {
      _refreshText(force: true);
    }
    if (a.toLeft != b.toLeft || a.gap != b.gap || a.mode != b.mode || a.text != b.text) {
      _clock.pos = 0;
      _clock.time = 0;
    }
    if (a.usesTokens != b.usesTokens) _setupTokenTimer();
  }

  Future<void> _rasterize() async {
    final cfg = widget.config;
    final gen = ++_gen;
    final r = await rasterizeSign(
      messages: _messages,
      prefix: _prefix,
      font: fontById(cfg.font),
      rows: cfg.rows,
      spacing: cfg.spacing,
    );
    if (!mounted || gen != _gen) return;
    setState(() => _bitmaps = r);
  }

  @override
  void dispose() {
    _tokenTimer?.cancel();
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SignPainter(
          config: widget.config,
          bitmaps: _bitmaps,
          messages: _messages,
          prefix: _prefix,
          clock: _clock,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

// ------------------------------------------------------------------ casova osa

/// Kde se ktera zprava prave nachazi.
class _Place {
  final int index;
  final double x; // levy okraj zpravy v okne
  final double yShift; // posun dolu jako zlomek vysky (prechody)
  final double reveal; // jaka cast sirky je odkryta (0 az 1)
  const _Place(this.index, this.x, {this.yShift = 0, this.reveal = 1});
}

const double _kTransitionTime = 0.45;

/// Spocita polohy zprav v okne. Jednotky jsou body (LED) nebo pixely (hladky text).
List<_Place> _layoutMessages({
  required SignConfig cfg,
  required List<double> widths,
  required double window,
  required double gap,
  required double pos,
  required double time,
  required double speed,
}) {
  if (widths.isEmpty || window <= 0) return const [];

  if (cfg.mode == DisplayMode.alternate) {
    final tIn = cfg.transition == Transition.cut ? 0.0 : _kTransitionTime;
    final v = math.max(1.0, speed);
    final durs = <double>[];
    var total = 0.0;
    for (final w in widths) {
      final d = w <= window ? tIn + cfg.hold : (window + w) / v;
      durs.add(d);
      total += d;
    }
    if (total <= 0) return const [];
    var u = time % total;
    var i = 0;
    while (i < durs.length - 1 && u >= durs[i]) {
      u -= durs[i];
      i++;
    }
    final w = widths[i];
    if (w <= window) {
      final x = (window - w) / 2;
      if (u < tIn) {
        final q = u / tIn;
        switch (cfg.transition) {
          case Transition.up:
            return [_Place(i, x, yShift: 1 - q)];
          case Transition.down:
            return [_Place(i, x, yShift: q - 1)];
          case Transition.wipe:
            return [_Place(i, x, reveal: q)];
          case Transition.cut:
            break;
        }
      }
      return [_Place(i, x)];
    }
    // Dlouha zprava se jednou cela projede.
    final dist = u * v;
    final x = cfg.toLeft ? window - dist : dist - w;
    return [_Place(i, x)];
  }

  // Rezim jizda.
  if (widths.length == 1 && cfg.centerIfFits && widths[0] <= window) {
    return [_Place(0, (window - widths[0]) / 2)];
  }
  // Pas: [mezera][zprava 1][mezera][zprava 2]... a stale dokola.
  // Jizda doprava je zrcadlovy obraz jizdy doleva, poradi zprav zustava.
  final order = List<int>.generate(widths.length, (i) => i);
  final starts = <double>[];
  var len = 0.0;
  for (final i in order) {
    len += gap;
    starts.add(len);
    len += widths[i];
  }
  if (len <= 0) return const [];
  final out = <_Place>[];
  for (var k = 0; k < order.length; k++) {
    final i = order[k];
    final w = widths[i];
    var x = ((starts[k] - pos) % len) - len;
    while (x < window) {
      if (x + w > 0) {
        out.add(_Place(i, cfg.toLeft ? x : window - x - w));
      }
      x += len;
    }
  }
  return out;
}

// ------------------------------------------------------------------ malir

class _SignPainter extends CustomPainter {
  final SignConfig config;
  final SignBitmaps? bitmaps;
  final List<String> messages;
  final String prefix;
  final _Clock clock;

  _SignPainter({
    required this.config,
    required this.bitmaps,
    required this.messages,
    required this.prefix,
    required this.clock,
  }) : super(repaint: clock);

  // Mezipamet pro hladky rezim.
  List<TextPainter>? _tps;
  TextPainter? _pp;
  double _tpHeight = -1;

  // Mezipamet pro zhasnute body.
  ui.Picture? _unlit;
  Size _unlitSize = Size.zero;

  bool get _rainbow => config.color == kRainbow;

  Color get _base {
    final c = config.baseColor;
    return config.dim >= 0.999 ? c : Color.lerp(Colors.black, c, config.dim)!;
  }

  bool _blinkOn() {
    if (config.blink == 0) return true;
    final period = config.blink == 1 ? 1.2 : 0.5;
    return (clock.wall % period) < period * 0.6;
  }

  ui.Shader _rainbowShader(double width) {
    final shift = (clock.wall * 80) % math.max(width, 1);
    const hues = [0.0, 45.0, 90.0, 160.0, 210.0, 270.0, 320.0, 360.0];
    final v = config.dim.clamp(0.2, 1.0).toDouble();
    final colors = [for (final h in hues) HSVColor.fromAHSV(1, h % 360, 0.85, v).toColor()];
    final stops = [for (var i = 0; i < hues.length; i++) i / (hues.length - 1)];
    return ui.Gradient.linear(
      Offset(-shift, 0),
      Offset(width - shift, 0),
      colors,
      stops,
      ui.TileMode.repeated,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bg = config.style == PanelStyle.flipDot ? const Color(0xFF050505) : Colors.black;
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (config.mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    if (config.isDots) {
      _paintDots(canvas, size);
    } else {
      _paintSmooth(canvas, size);
    }
    canvas.restore();
  }

  double _gapFor(double window, double shortGap) => switch (config.gap) {
        GapMode.full => window,
        GapMode.half => math.max(4, window / 2),
        GapMode.short => shortGap,
      };

  // ---------------------------------------------------------------- LED body

  static int _hash(int x, int y) {
    var h = (x * 374761393 + y * 668265263) & 0x7fffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
    return h ^ (h >> 16);
  }

  void _paintDots(Canvas canvas, Size size) {
    final rows = config.rows;
    final pitch = size.height / rows;
    final cols = math.max(1, (size.width / pitch).floor());
    final x0 = (size.width - cols * pitch) / 2;
    final style = config.style;
    final base = _base;

    final double d = switch (style) {
      PanelStyle.ledSquare => pitch * 0.84,
      PanelStyle.flipDot => pitch * 0.92,
      _ => pitch * 0.74,
    };
    final cap = style == PanelStyle.ledSquare ? StrokeCap.square : StrokeCap.round;

    // Zhasnute body: jednou nakreslit a pak jen prehravat.
    if (_unlit == null || _unlitSize != size) {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      final pts = Float32List(cols * rows * 2);
      var i = 0;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < cols; x++) {
          pts[i++] = x0 + (x + 0.5) * pitch;
          pts[i++] = (y + 0.5) * pitch;
        }
      }
      final Color off;
      if (style == PanelStyle.flipDot) {
        off = const Color(0xFF1B1B1B);
      } else if (_rainbow) {
        off = const Color(0xFF141414);
      } else {
        off = Color.lerp(Colors.black, config.baseColor, 0.11)!;
      }
      c.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = off
          ..strokeWidth = d
          ..strokeCap = cap,
      );
      _unlit = rec.endRecording();
      _unlitSize = size;
    }
    canvas.drawPicture(_unlit!);

    final bm = bitmaps;
    if (bm == null || !_blinkOn()) return;

    // Snimek: ktere body sviti.
    final fb = Uint8List(cols * rows);

    void blit(DotBitmap b, int left, int minCol, int maxCol, {int shiftY = 0, int reveal = 1 << 30}) {
      for (var x = 0; x < b.width && x < reveal; x++) {
        final col = left + x;
        if (col < minCol || col >= maxCol) continue;
        for (var y = 0; y < rows; y++) {
          final sy = y - shiftY;
          if (sy < 0 || sy >= b.height) continue;
          if (b.lit(x, sy)) fb[y * cols + col] = 1;
        }
      }
    }

    // Pevny text vlevo.
    final pb = bm.prefix;
    var start = 0;
    if (pb.width > 0) {
      blit(pb, 0, 0, cols);
      start = math.min(cols, pb.width + 2);
    }

    final window = cols - start;
    if (window > 0 && bm.messages.isNotEmpty) {
      final widths = [for (final m in bm.messages) m.width.toDouble()];
      final places = _layoutMessages(
        cfg: config,
        widths: widths,
        window: window.toDouble(),
        gap: _gapFor(window.toDouble(), math.max(3, rows / 2).toDouble()),
        pos: clock.pos.floorToDouble(),
        time: clock.time,
        speed: config.speed,
      );
      for (final p in places) {
        final b = bm.messages[p.index];
        blit(
          b,
          start + p.x.round(),
          start,
          cols,
          shiftY: (p.yShift * rows).round(),
          reveal: p.reveal >= 1 ? 1 << 30 : (p.reveal * b.width).floor(),
        );
      }
    }

    if (config.invert) {
      for (var i = 0; i < fb.length; i++) {
        fb[i] ^= 1;
      }
    }

    // Body rozdelime podle jasu (opotrebeny panel ma tri urovne a mrtve body).
    const levels = [0.68, 0.84, 1.0];
    final buckets = config.worn ? List<Float32List>.generate(3, (_) => Float32List(cols * rows * 2)) : null;
    final counts = [0, 0, 0];
    final all = buckets == null ? Float32List(cols * rows * 2) : null;
    var n = 0;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (fb[y * cols + x] == 0) continue;
        final px = x0 + (x + 0.5) * pitch;
        final py = (y + 0.5) * pitch;
        if (buckets != null) {
          final h = _hash(x, y);
          if (h % 1000 < 12) continue; // mrtvy bod
          final l = (h >> 10) % 3;
          final b = buckets[l];
          b[counts[l]++] = px;
          b[counts[l]++] = py;
        } else {
          all![n++] = px;
          all[n++] = py;
        }
      }
    }

    void drawGroup(Float32List data, int len, double level) {
      if (len == 0) return;
      final pts = Float32List.sublistView(data, 0, len);
      final paint = Paint()
        ..strokeCap = cap
        ..strokeWidth = d;
      final color = level >= 1 ? base : Color.lerp(Colors.black, base, level)!;
      if (_rainbow) {
        paint.shader = _rainbowShader(size.width);
        paint.color = Color.fromRGBO(0, 0, 0, level);
      } else {
        paint.color = color;
      }

      if (config.glow && style != PanelStyle.flipDot) {
        final glow = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = pitch * 1.5
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, pitch * 0.35);
        if (_rainbow) {
          glow.shader = _rainbowShader(size.width);
          glow.color = Color.fromRGBO(255, 255, 255, 0.33 * level * config.dim);
        } else {
          glow.color = color.withValues(alpha: 0.35 * config.dim);
        }
        canvas.drawRawPoints(ui.PointMode.points, pts, glow);
      }
      canvas.drawRawPoints(ui.PointMode.points, pts, paint);

      // Svetlejsi stred LED, at to vypada jako opravdova dioda.
      if (style != PanelStyle.flipDot) {
        final hot = Paint()
          ..strokeCap = cap
          ..strokeWidth = d * 0.42
          ..color = Colors.white.withValues(alpha: 0.28 * level * config.dim);
        canvas.drawRawPoints(ui.PointMode.points, pts, hot);
      }
    }

    if (buckets != null) {
      for (var l = 0; l < 3; l++) {
        drawGroup(buckets[l], counts[l], levels[l]);
      }
    } else {
      drawGroup(all!, n, 1);
    }
  }

  // ----------------------------------------------------------- hladky text

  double _fontSize(Size size) => size.height * 0.66;

  void _ensureText(Size size) {
    if (_tps != null && _tpHeight == size.height) return;
    final f = fontById(config.font);
    final fs = _fontSize(size);
    final sp = config.spacing * fs * 0.06;
    for (final t in _tps ?? const <TextPainter>[]) {
      t.dispose();
    }
    _pp?.dispose();
    TextPainter make(String s) => TextPainter(
          text: TextSpan(text: s, style: f.style(fs, spacing: sp)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
    _tps = [for (final m in messages) make(m)];
    _pp = make(prefix);
    _tpHeight = size.height;
  }

  void _paintSmooth(Canvas canvas, Size size) {
    _ensureText(size);
    final f = fontById(config.font);
    final fs = _fontSize(size);
    final sp = config.spacing * fs * 0.06;
    final tps = _tps!;
    final pp = _pp!;
    final on = _blinkOn();

    if (config.invert && on) {
      final bgPaint = Paint();
      if (_rainbow) {
        bgPaint.shader = _rainbowShader(size.width);
      } else {
        bgPaint.color = _base;
      }
      canvas.drawRect(Offset.zero & size, bgPaint);
    }
    if (!on) return;

    Paint fill() {
      final p = Paint();
      if (config.invert) {
        p.color = Colors.black;
      } else if (_rainbow) {
        p.shader = _rainbowShader(size.width);
      } else {
        p.color = _base;
      }
      return p;
    }

    void drawText(String s, double x, double yShift) {
      final y = (size.height - tps.first.height) / 2 + yShift;
      if (config.glow && !config.invert) {
        final g = fill()..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, size.height * 0.04);
        final gp = TextPainter(
          text: TextSpan(text: s, style: f.style(fs, spacing: sp, foreground: g)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        gp.paint(canvas, Offset(x, y));
        gp.dispose();
      }
      final tp2 = TextPainter(
        text: TextSpan(text: s, style: f.style(fs, spacing: sp, foreground: fill())),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      tp2.paint(canvas, Offset(x, y));
      tp2.dispose();
    }

    final margin = size.height * 0.12;
    var start = 0.0;
    if (prefix.isNotEmpty) {
      drawText(prefix, margin, 0);
      start = margin + pp.width + margin;
    }
    final window = size.width - start;
    if (window <= 0 || messages.isEmpty || tps.isEmpty) return;

    final unit = size.height / 16; // 1 bod rychlosti = 1/16 vysky
    final places = _layoutMessages(
      cfg: config,
      widths: [for (final t in tps) t.width],
      window: window,
      gap: _gapFor(window, size.height * 0.6),
      pos: clock.pos * unit,
      time: clock.time,
      speed: config.speed * unit,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(start, 0, window, size.height));
    for (final p in places) {
      final w = tps[p.index].width;
      if (p.reveal < 1) {
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(start + p.x, 0, w * p.reveal, size.height));
      }
      drawText(messages[p.index], start + p.x, p.yShift * size.height);
      if (p.reveal < 1) canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SignPainter old) =>
      old.config != config || old.bitmaps != bitmaps || old.messages != messages;
}

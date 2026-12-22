import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'prompter_models.dart';
import 'i18n.dart';

/// Jeden odstavec textu, uz rozlozeny na radky.
class PrompterPara {
  final TextPainter tp;
  final double top;
  final double height;
  PrompterPara(this.tp, this.top, this.height);
}

/// Rozlozeny text pro danou sirku obrazovky a nastaveni.
class PrompterLayout {
  final List<PrompterPara> paras;

  /// Posun, pri kterem je na cteci linii radek KONEC.
  final double endY;
  final double lineHeight;
  final double marginX;
  final int words;

  /// Posuny, na kterych je znacka [PAUZA].
  final List<double> pauses;
  final double pxPerWord;

  PrompterLayout._(this.paras, this.endY, this.lineHeight, this.marginX, this.words, this.pauses, this.pxPerWord);

  /// Pixely za sekundu pro danou rychlost ve slovech za minutu.
  double pps(double wpm) => math.max(4, wpm / 60 * pxPerWord);

  double secondsLeft(double offset, double wpm) => math.max(0, endY - offset) / pps(wpm);

  void dispose() {
    for (final p in paras) {
      p.tp.dispose();
    }
  }

  static PrompterLayout build(String text, PrompterSettings s, Size size) {
    final cs = s.colors;
    final base = s.baseStyle();
    final fs = s.fontSize;
    final lh = fs * s.lineHeight;
    final marginX = size.width * s.margin;
    final width = math.max(60.0, size.width - 2 * marginX);
    final align = s.center ? TextAlign.center : TextAlign.left;

    final noteStyle = TextStyle(
      color: cs.note,
      fontStyle: FontStyle.italic,
      fontSize: fs * 0.72,
      fontWeight: FontWeight.w500,
    );
    final pauseStyle = TextStyle(
      color: const Color(0xFFFF453A),
      fontSize: fs * 0.5,
      fontWeight: FontWeight.w800,
      fontStyle: FontStyle.normal,
      letterSpacing: fs * 0.08,
    );

    final paras = <PrompterPara>[];
    final pauses = <double>[];
    var words = 0;
    var y = 0.0;

    for (final line in text.split('\n')) {
      if (line.trim().isEmpty) {
        y += lh * 0.55;
        continue;
      }
      final spans = <InlineSpan>[];
      final pauseIdx = <int>[];
      var len = 0;
      var last = 0;

      void plain(String t) {
        if (t.isEmpty) return;
        final shown = s.upper ? t.toUpperCase() : t;
        spans.add(TextSpan(text: shown));
        len += shown.length;
        words += countSpokenWords(t);
      }

      for (final m in kBracketRe.allMatches(line)) {
        plain(line.substring(last, m.start));
        if (isPauseMarker(m[1]!)) {
          pauseIdx.add(len);
          final label = tr('■ PAUZA ■');
          spans.add(TextSpan(text: label, style: pauseStyle));
          len += label.length;
        } else {
          final t = m[0]!;
          spans.add(TextSpan(text: t, style: noteStyle));
          len += t.length;
        }
        last = m.end;
      }
      plain(line.substring(last));

      final tp = TextPainter(
        text: TextSpan(style: base, children: spans),
        textAlign: align,
        textDirection: TextDirection.ltr,
      )..layout(minWidth: width, maxWidth: width);
      paras.add(PrompterPara(tp, y, tp.height));
      for (final i in pauseIdx) {
        final o = tp.getOffsetForCaret(TextPosition(offset: i), Rect.zero);
        pauses.add(y + o.dy);
      }
      y += tp.height + lh * 0.3;
    }

    final endY = y;
    final endTp = TextPainter(
      text: TextSpan(
        text: tr('■ KONEC ■'),
        style: base.merge(pauseStyle).copyWith(color: cs.fg.withValues(alpha: 0.45)),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: width, maxWidth: width);
    paras.add(PrompterPara(endTp, endY, endTp.height));

    final pxPerWord = words > 0 ? math.max(endY, 1.0) / words : lh;
    return PrompterLayout._(paras, endY, lh, marginX, words, pauses, pxPerWord);
  }
}

/// Drzi posledni rozlozeni a znovu ho spocita jen pri zmene.
class PrompterLayoutCache {
  String? _key;
  PrompterLayout? _layout;

  PrompterLayout get(String text, PrompterSettings s, Size size) {
    final key = [
      text.hashCode,
      text.length,
      s.font,
      s.fontSize.toStringAsFixed(2),
      s.lineHeight.toStringAsFixed(3),
      s.margin.toStringAsFixed(3),
      s.center,
      s.bold,
      s.upper,
      s.scheme,
      size.width.toStringAsFixed(1),
      size.height.toStringAsFixed(1),
    ].join('|');
    if (key != _key || _layout == null) {
      _layout?.dispose();
      _layout = PrompterLayout.build(text, s, size);
      _key = key;
    }
    return _layout!;
  }

  void dispose() {
    _layout?.dispose();
    _layout = null;
  }
}

/// Stav prehravani sdileny s malirem.
class PrompterClock extends ChangeNotifier {
  double offset = 0;
  double elapsed = 0;

  /// Zbyvajici sekundy odpoctu, 0 = zadny odpocet.
  double countdown = 0;
  bool playing = false;
  bool ended = false;
  void changed() => notifyListeners();
}

class PrompterPainter extends CustomPainter {
  final PrompterLayout layout;
  final PrompterSettings settings;
  final PrompterClock clock;
  final bool preview;

  PrompterPainter({
    required this.layout,
    required this.settings,
    required this.clock,
    this.preview = false,
  }) : super(repaint: clock);

  static const Color kArrow = Color(0xFFFF453A);

  @override
  void paint(Canvas canvas, Size size) {
    final s = settings;
    final cs = s.colors;
    canvas.drawRect(Offset.zero & size, Paint()..color = cs.bg);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (s.flipX) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    if (s.flipY) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }

    final lh = layout.lineHeight;
    final markerY = size.height * s.markerPos;
    final top = markerY - lh / 2 - clock.offset;

    // Pas cteci linie.
    if (s.marker) {
      canvas.drawRect(
        Rect.fromLTWH(0, markerY - lh * 0.55, size.width, lh * 1.1),
        Paint()..color = cs.fg.withValues(alpha: 0.07),
      );
    }

    for (final p in layout.paras) {
      final y = top + p.top;
      if (y > size.height) break;
      if (y + p.height < 0) continue;
      p.tp.paint(canvas, Offset(layout.marginX, y));
    }

    // Ztmaveni textu mimo ctecí linii.
    if (s.fade) {
      final fadeTop = markerY - lh * 0.75;
      if (fadeTop > 0) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, fadeTop),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, fadeTop),
              [cs.bg.withValues(alpha: 0.88), cs.bg.withValues(alpha: 0.25)],
            ),
        );
      }
      final fadeBot = markerY + lh * 1.6;
      if (fadeBot < size.height) {
        canvas.drawRect(
          Rect.fromLTWH(0, fadeBot, size.width, size.height - fadeBot),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, fadeBot),
              Offset(0, size.height),
              [cs.bg.withValues(alpha: 0.0), cs.bg.withValues(alpha: 0.75)],
            ),
        );
      }
    }

    // Sipka u ctecí linie.
    if (s.marker) {
      final w = (lh * 0.38).clamp(12.0, 40.0);
      final h = w * 1.1;
      void arrow(double x, bool pointRight) {
        final path = Path();
        if (pointRight) {
          path
            ..moveTo(x, markerY - h / 2)
            ..lineTo(x + w, markerY)
            ..lineTo(x, markerY + h / 2);
        } else {
          path
            ..moveTo(x + w, markerY - h / 2)
            ..lineTo(x, markerY)
            ..lineTo(x + w, markerY + h / 2);
        }
        path.close();
        canvas.drawPath(path, Paint()..color = kArrow);
      }

      arrow(4, true);
      if (s.center) arrow(size.width - 4 - w, false);
    }

    // Cas a prubeh dole.
    if (s.showTime && !preview) {
      final progress = layout.endY > 0 ? (clock.offset / layout.endY).clamp(0.0, 1.0) : 0.0;
      canvas.drawRect(
        Rect.fromLTWH(0, size.height - 3, size.width * progress, 3),
        Paint()..color = cs.fg.withValues(alpha: 0.35),
      );
      final left = layout.secondsLeft(clock.offset, s.wpm);
      final fs = (size.height * 0.035).clamp(11.0, 18.0);
      final tp = TextPainter(
        text: TextSpan(
          text: '${formatDuration(clock.elapsed)}   ${tr('ZBÝVÁ')} ${formatDuration(left)}   ${tr('{n} SL/MIN', {
                'n': s.wpm.round()
              })}',
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: fs,
            color: cs.fg.withValues(alpha: 0.5),
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Podklad, at se cas neprekryva s ctenym textem.
      canvas.drawRect(
        Rect.fromLTWH(0, size.height - tp.height - 16, size.width, tp.height + 13),
        Paint()..color = cs.bg,
      );
      tp.paint(canvas, Offset(12, size.height - tp.height - 10));
      tp.dispose();
    }

    // Odpocet pred startem.
    if (clock.countdown > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black.withValues(alpha: 0.55));
      final n = clock.countdown.ceil();
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            fontFamily: 'Jersey15',
            fontSize: size.shortestSide * 0.5,
            color: const Color(0xFFFFA21F),
            shadows: const [Shadow(color: Color(0xAAFFA21F), blurRadius: 30)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));
      tp.dispose();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PrompterPainter old) =>
      old.layout != layout || old.settings != settings || old.preview != preview;
}

/// Staticky nahled prompteru (zacatek textu) se stejnym vykreslenim jako pri cteni.
class PrompterPreview extends StatefulWidget {
  final String text;
  final PrompterSettings settings;
  final Size screen;
  const PrompterPreview({super.key, required this.text, required this.settings, required this.screen});

  @override
  State<PrompterPreview> createState() => _PrompterPreviewState();
}

class _PrompterPreviewState extends State<PrompterPreview> {
  final PrompterLayoutCache _cache = PrompterLayoutCache();
  final PrompterClock _clock = PrompterClock();

  @override
  void dispose() {
    _cache.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Kreslime ve skutecne velikosti obrazovky a zmensime, aby nahled odpovidal.
    final screen = widget.screen;
    final layout = _cache.get(widget.text, widget.settings, screen);
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: screen.width,
        height: screen.height,
        child: CustomPaint(
          painter: PrompterPainter(
            layout: layout,
            settings: widget.settings,
            clock: _clock,
            preview: true,
          ),
        ),
      ),
    );
  }
}

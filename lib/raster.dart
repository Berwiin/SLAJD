import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'fonts.dart';

/// Text prevedeny na mrizku bodu (1 = sviti).
class DotBitmap {
  final int width;
  final int height;
  final Uint8List data;
  const DotBitmap(this.width, this.height, this.data);

  static final DotBitmap empty = DotBitmap(0, 0, Uint8List(0));

  bool lit(int x, int y) => data[y * width + x] != 0;
}

class SignBitmaps {
  /// Jedna bitmapa pro kazdou zpravu (radek textu).
  final List<DotBitmap> messages;
  final DotBitmap prefix;
  const SignBitmaps(this.messages, this.prefix);
}

class _Raw {
  final int w, h;
  final Uint8List mask;
  final int top, bottom, left, right; // inkoust, -1 kdyz nic
  final double advance;
  _Raw(this.w, this.h, this.mask, this.top, this.bottom, this.left, this.right, this.advance);
  bool get hasInk => top >= 0;
  int get inkHeight => hasInk ? bottom - top + 1 : 0;
}

Future<_Raw> _render(String text, FontSpec f, double size, double spacing) async {
  final tp = TextPainter(
    text: TextSpan(text: text, style: f.style(size, spacing: spacing)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final pad = (size * 0.7).ceil() + 2;
  final w = tp.width.ceil() + pad * 2;
  final h = tp.height.ceil() + pad * 2;
  final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  // Zakladni linku zarovname na cely pixel, aby pixelova pisma zustala ostra.
  final y0 = (pad + base).roundToDouble() - base;

  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  tp.paint(canvas, Offset(pad.toDouble(), y0));
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  img.dispose();
  pic.dispose();
  final advance = tp.width;
  tp.dispose();

  final mask = Uint8List(w * h);
  var top = -1, bottom = -1, left = w, right = -1;
  if (bd != null) {
    final bytes = bd.buffer.asUint8List();
    final threshold = f.isPixel ? 128 : 110;
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        if (bytes[(row + x) * 4 + 3] >= threshold) {
          mask[row + x] = 1;
          if (top < 0) top = y;
          bottom = y;
          if (x < left) left = x;
          if (x > right) right = x;
        }
      }
    }
  }
  if (top < 0) left = -1;
  return _Raw(w, h, mask, top, bottom, left, right, advance);
}

final Map<String, SignBitmaps> _cache = {};

/// Prevede zpravy (a pevny text vlevo) na body tak, aby se vesly do [rows] radku.
/// Vsechny zpravy maji stejnou velikost pisma.
Future<SignBitmaps> rasterizeSign({
  required List<String> messages,
  required String prefix,
  required FontSpec font,
  required int rows,
  required int spacing,
}) async {
  final key = '${font.id}|$rows|$spacing|$prefix|${messages.join('\n')}';
  final hit = _cache[key];
  if (hit != null) return hit;

  // Velikost se ladi podle znaku, ktere se opravdu zobrazi.
  final chars = <String>{};
  for (final r in (messages.join() + prefix).runes) {
    final c = String.fromCharCode(r);
    if (c.trim().isNotEmpty) chars.add(c);
  }
  final measure = chars.isEmpty ? 'A' : chars.join();
  final sp = spacing.toDouble();

  double size;
  _Raw ref;
  if (font.isPixel) {
    var n = 1;
    size = font.pxEm!;
    ref = await _render(measure, font, size, sp);
    while (n < 40) {
      final s2 = font.pxEm! * (n + 1);
      final r2 = await _render(measure, font, s2, sp);
      if (r2.inkHeight > rows) break;
      n++;
      size = s2;
      ref = r2;
    }
  } else {
    var lo = 3.0, hi = rows * 3.0;
    size = lo;
    ref = await _render(measure, font, lo, sp);
    for (var i = 0; i < 10; i++) {
      final mid = (lo + hi) / 2;
      final r = await _render(measure, font, mid, sp);
      if (r.inkHeight <= rows) {
        lo = mid;
        size = mid;
        ref = r;
      } else {
        hi = mid;
      }
    }
  }

  // Svisle umisteni spolecne pro text i prefix: inkoust mereneho vzorku na stred.
  final inkH = ref.inkHeight;
  final top = ref.hasInk ? ref.top - ((rows - inkH) ~/ 2) : 0;

  Future<DotBitmap> crop(String s) async {
    if (s.isEmpty) return DotBitmap.empty;
    final raw = await _render(s, font, size, sp);
    if (!raw.hasInk) {
      // Jen mezery: prazdny usek odpovidajici sirky.
      final w = raw.advance.round().clamp(1, 4000);
      return DotBitmap(w, rows, Uint8List(w * rows));
    }
    final w = raw.right - raw.left + 1;
    final out = Uint8List(w * rows);
    for (var y = 0; y < rows; y++) {
      final sy = top + y;
      if (sy < 0 || sy >= raw.h) continue;
      for (var x = 0; x < w; x++) {
        out[y * w + x] = raw.mask[sy * raw.w + raw.left + x];
      }
    }
    return DotBitmap(w, rows, out);
  }

  final bitmaps = <DotBitmap>[];
  for (final m in messages) {
    bitmaps.add(await crop(m));
  }
  final result = SignBitmaps(bitmaps, await crop(prefix));
  if (_cache.length > 40) _cache.clear();
  _cache[key] = result;
  return result;
}

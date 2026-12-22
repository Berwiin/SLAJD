import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'prompter_models.dart';
import 'prompter_view.dart';
import 'store.dart';
import 'ui.dart';
import 'i18n.dart';

/// Cteni textu pres celou obrazovku.
/// Vraci upravene nastaveni (rychlost, velikost pisma, zrcadleni), at se pamatuje.
class PrompterPlayerPage extends StatefulWidget {
  final Script script;
  final PrompterSettings settings;
  const PrompterPlayerPage({super.key, required this.script, required this.settings});

  @override
  State<PrompterPlayerPage> createState() => _PrompterPlayerPageState();
}

class _PrompterPlayerPageState extends State<PrompterPlayerPage> with SingleTickerProviderStateMixin {
  late PrompterSettings _s = widget.settings;
  final PrompterClock _clock = PrompterClock();
  final PrompterLayoutCache _cache = PrompterLayoutCache();
  final FocusNode _focus = FocusNode();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  PrompterLayout? _layout;
  bool _ui = false;
  Timer? _toast;
  String? _toastText;

  // Zmena velikosti pisma dvema prsty.
  double _scaleStartFs = 52;
  double? _keepFraction;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(_s.landscape
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    NativeScreen.keepAwake(true);
    NativeScreen.fullscreen(true);
    if (_s.maxBrightness) NativeScreen.maxBrightness(true);
    _startFromTop();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _toast?.cancel();
    _ticker.dispose();
    _cache.dispose();
    _clock.dispose();
    _focus.dispose();
    NativeScreen.keepAwake(false);
    NativeScreen.fullscreen(false);
    NativeScreen.maxBrightness(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  // ------------------------------------------------------------------ beh

  void _startFromTop() {
    _clock.offset = 0;
    _clock.elapsed = 0;
    _clock.ended = false;
    if (_s.countdown > 0) {
      _clock.countdown = _s.countdown.toDouble();
      _clock.playing = false;
    } else {
      _clock.countdown = 0;
      _clock.playing = true;
    }
    _ui = false;
    _clock.changed();
  }

  void _onTick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.25) return;

    if (_clock.countdown > 0) {
      final before = _clock.countdown.ceil();
      _clock.countdown -= dt;
      if (_clock.countdown <= 0) {
        _clock.countdown = 0;
        _clock.playing = true;
        HapticFeedback.heavyImpact();
      } else if (_clock.countdown.ceil() != before) {
        HapticFeedback.selectionClick();
      }
      _clock.changed();
      return;
    }

    final lay = _layout;
    if (!_clock.playing || lay == null) return;
    final old = _clock.offset;
    var next = old + dt * lay.pps(_s.wpm);
    _clock.elapsed += dt;

    if (_s.autoPause) {
      for (final p in lay.pauses) {
        if (p > old + 0.01 && p <= next) {
          next = p;
          _clock.playing = false;
          HapticFeedback.mediumImpact();
          _showUi();
          break;
        }
      }
    }
    if (next >= lay.endY) {
      if (_s.loop) {
        next = 0;
      } else {
        next = lay.endY;
        _clock.playing = false;
        _clock.ended = true;
        _showUi();
      }
    }
    _clock.offset = next;
    _clock.changed();
  }

  void _toggle() {
    if (_clock.countdown > 0) {
      // Klepnuti behem odpoctu ho preskoci.
      _clock.countdown = 0;
      _clock.playing = true;
      _clock.changed();
      return;
    }
    if (_clock.ended) {
      _startFromTop();
      setState(() {});
      return;
    }
    HapticFeedback.lightImpact();
    _clock.playing = !_clock.playing;
    _clock.changed();
    setState(() => _ui = !_clock.playing);
  }

  void _showUi() {
    if (mounted) setState(() => _ui = true);
  }

  void _nudge(double px) {
    final lay = _layout;
    if (lay == null) return;
    _clock.offset = (_clock.offset + px).clamp(0.0, lay.endY);
    if (_clock.offset < lay.endY) _clock.ended = false;
    _clock.changed();
  }

  void _speed(double delta) {
    HapticFeedback.selectionClick();
    setState(() => _s = _s.copyWith(wpm: (_s.wpm + delta).clamp(40, 320).toDouble()));
    _flash(tr('{n} slov/min', {'n': _s.wpm.round()}));
  }

  void _cycleMirror() {
    HapticFeedback.selectionClick();
    setState(() => _s = _s.copyWith(mirror: (_s.mirror + 1) % 4));
    _flash(tr('Zrcadlení: {m}', {'m': tr(kMirrorNames[_s.mirror])}));
  }

  void _flash(String text) {
    _toast?.cancel();
    setState(() => _toastText = text);
    _toast = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _toastText = null);
    });
  }

  void _restart() {
    HapticFeedback.mediumImpact();
    _startFromTop();
    setState(() {});
  }

  void _close() => Navigator.of(context).pop(_s);

  Future<void> _persist() => PrompterStore.saveSettings(_s);

  // ------------------------------------------------------------------ gesta

  void _onScaleStart(ScaleStartDetails d) {
    _scaleStartFs = _s.fontSize;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount >= 2) {
      final fs = (_scaleStartFs * d.scale).clamp(20.0, 160.0);
      if ((fs - _s.fontSize).abs() < 0.5) return;
      final lay = _layout;
      if (lay != null && lay.endY > 0) _keepFraction = _clock.offset / lay.endY;
      setState(() => _s = _s.copyWith(fontSize: fs));
    } else {
      // Obsah jde za prstem i pri svislem zrcadleni.
      final dir = _s.flipY ? -1.0 : 1.0;
      _nudge(-d.focalPointDelta.dy * dir);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final lh = _layout?.lineHeight ?? 60;
    if (k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.mediaPlayPause ||
        k == LogicalKeyboardKey.mediaPlay ||
        k == LogicalKeyboardKey.mediaPause) {
      if (e is KeyDownEvent) _toggle();
    } else if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.pageDown) {
      _nudge(lh * (k == LogicalKeyboardKey.pageDown ? 4 : 1.5));
    } else if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.pageUp) {
      _nudge(-lh * (k == LogicalKeyboardKey.pageUp ? 4 : 1.5));
    } else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.mediaFastForward) {
      _speed(10);
    } else if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.mediaRewind) {
      _speed(-10);
    } else if (k == LogicalKeyboardKey.keyR || k == LogicalKeyboardKey.home) {
      _restart();
    } else if (k == LogicalKeyboardKey.keyM) {
      _cycleMirror();
    } else if (k == LogicalKeyboardKey.escape) {
      _close();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ------------------------------------------------------------------ vzhled

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: _s.colors.bg,
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: MouseRegion(
            // Kurzor mysi pri prehravani nerusi.
            cursor: _ui ? MouseCursor.defer : SystemMouseCursors.none,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: (_) => _persist(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(builder: (context, c) {
                    final size = c.biggest;
                    final lay = _cache.get(widget.script.body, _s, size);
                    if (!identical(lay, _layout)) {
                      final keep = _keepFraction;
                      if (keep != null) {
                        _clock.offset = keep * lay.endY;
                        _keepFraction = null;
                      } else if (_layout != null && _layout!.endY > 0) {
                        // Napr. otoceni displeje: drzime stejne misto v textu.
                        _clock.offset = _clock.offset / _layout!.endY * lay.endY;
                      }
                      _layout = lay;
                    }
                    return CustomPaint(
                      size: size,
                      painter: PrompterPainter(layout: lay, settings: _s, clock: _clock),
                    );
                  }),
                  IgnorePointer(
                    ignoring: !_ui,
                    child: AnimatedOpacity(
                      opacity: _ui ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: _controls(),
                    ),
                  ),
                  if (_toastText != null)
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kAmber.withValues(alpha: 0.6)),
                          ),
                          child: Text(_toastText!,
                              style: const TextStyle(color: kAmber, fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    Widget btn(IconData icon, VoidCallback onTap, {double size = 26, bool accent = false}) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: accent ? kAmber : Colors.black.withValues(alpha: 0.75),
              shape: BoxShape.circle,
              border: Border.all(color: accent ? kAmber : Colors.white24),
            ),
            child: Icon(icon, color: accent ? Colors.black : Colors.white, size: size),
          ),
        );

    final lay = _layout;
    final end = (lay?.endY ?? 1).clamp(1.0, double.infinity);
    final pos = (_clock.offset / end).clamp(0.0, 1.0);
    final status = _clock.ended ? tr('KONEC  ·  klepni pro start znovu') : tr('PAUZA  ·  klepni pro pokračování');

    return Container(
      color: Colors.black.withValues(alpha: 0.35),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Stack(
            children: [
              Align(alignment: Alignment.topLeft, child: btn(Icons.close_rounded, _close)),
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: _cycleMirror,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.flip_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(tr(kMirrorNames[_s.mirror]).toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 12, letterSpacing: 1.2)),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(status,
                      style: const TextStyle(
                          color: kAmber, fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Slider(
                        value: pos,
                        onChanged: (v) {
                          _clock.offset = v * end;
                          _clock.ended = false;
                          _clock.changed();
                          setState(() {});
                        },
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        btn(Icons.replay_rounded, _restart),
                        const SizedBox(width: 14),
                        btn(Icons.remove_rounded, () => _speed(-10)),
                        const SizedBox(width: 14),
                        btn(_clock.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, _toggle,
                            size: 32, accent: true),
                        const SizedBox(width: 14),
                        btn(Icons.add_rounded, () => _speed(10)),
                        const SizedBox(width: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(tr('{n} SL/MIN', {'n': _s.wpm.round()}),
                              style: const TextStyle(color: kAmber, fontSize: 12, letterSpacing: 1.5)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

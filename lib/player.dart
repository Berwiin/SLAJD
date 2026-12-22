import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ui.dart';
import 'models.dart';
import 'panel.dart';
import 'store.dart';
import 'i18n.dart';

/// Cela obrazovka na sirku, jen jezdici text.
/// Klepnuti ukaze ovladani, ktere samo zase zmizi.
class PlayerPage extends StatefulWidget {
  final SignConfig config;
  const PlayerPage({super.key, required this.config});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late SignConfig _cfg = widget.config;
  bool _paused = false;
  bool _ui = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    NativeScreen.keepAwake(true);
    NativeScreen.fullscreen(true);
    if (_cfg.maxBrightness) NativeScreen.maxBrightness(true);
  }

  @override
  void dispose() {
    _hide?.cancel();
    NativeScreen.keepAwake(false);
    NativeScreen.fullscreen(false);
    NativeScreen.maxBrightness(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _showUi() {
    setState(() => _ui = true);
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _ui = false);
    });
  }

  void _close() => Navigator.of(context).pop(_cfg);

  void _speed(double f) {
    HapticFeedback.selectionClick();
    setState(() => _cfg = _cfg.copyWith(speed: (_cfg.speed * f).clamp(2, 80).toDouble()));
    _showUi();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: MouseRegion(
            // Kurzor mysi pri prehravani nerusi.
            cursor: _ui ? MouseCursor.defer : SystemMouseCursors.none,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _ui ? setState(() => _ui = false) : _showUi(),
              onDoubleTap: () {
                HapticFeedback.lightImpact();
                setState(() => _paused = !_paused);
              },
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 400) _close();
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SignPanel(config: _cfg, paused: _paused),
                  IgnorePointer(
                    ignoring: !_ui,
                    child: AnimatedOpacity(
                      opacity: _ui ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: _controls(),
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

  /// Bluetooth klavesnice nebo ovladac.
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.mediaPlayPause) {
      if (e is KeyDownEvent) setState(() => _paused = !_paused);
    } else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.arrowUp) {
      _speed(1.25);
    } else if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowDown) {
      _speed(1 / 1.25);
    } else if (k == LogicalKeyboardKey.escape) {
      _close();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _controls() {
    Widget btn(IconData icon, VoidCallback onTap, {double size = 26}) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white, size: size),
          ),
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Align(alignment: Alignment.topLeft, child: btn(Icons.close_rounded, _close)),
            Align(
              alignment: Alignment.bottomCenter,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  btn(Icons.remove_rounded, () => _speed(1 / 1.25)),
                  const SizedBox(width: 14),
                  btn(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded, () {
                    setState(() => _paused = !_paused);
                    _showUi();
                  }, size: 30),
                  const SizedBox(width: 14),
                  btn(Icons.add_rounded, () => _speed(1.25)),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(tr('RYCHLOST {n}', {'n': _cfg.speed.round()}),
                        style: const TextStyle(color: kAmber, fontSize: 12, letterSpacing: 1.5)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'panel_home.dart';
import 'prompter_home.dart';
import 'ui.dart';

/// Hlavni obrazovka: logo, prepinac PANEL / PROMPTER a obsah vybraneho rezimu.
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  static const _kTab = 'tab';
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final t = p.getInt(_kTab) ?? 0;
      if (mounted && t != _tab) setState(() => _tab = t.clamp(0, 1));
    });
  }

  void _select(int t) {
    if (t == _tab) return;
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() => _tab = t);
    SharedPreferences.getInstance().then((p) => p.setInt(_kTab, t));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    // Skryta zalozka nebezi, at zbytecne nezere baterku.
                    TickerMode(enabled: _tab == 0, child: const PanelHome()),
                    TickerMode(enabled: _tab == 1, child: const PrompterHome()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    Widget tab(int i, String label, IconData icon) {
      final sel = _tab == i;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? kAmber : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: sel ? Colors.black : Colors.white60),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: sel ? Colors.black : Colors.white60,
                  )),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
      child: Row(
        children: [
          const Text(
            'SLAJD',
            style: TextStyle(
              fontFamily: 'Jersey15',
              fontSize: 38,
              color: kAmber,
              letterSpacing: 2,
              shadows: [Shadow(color: Color(0x88FFA21F), blurRadius: 14)],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: kCard2, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                tab(0, 'PANEL', Icons.grid_on_rounded),
                tab(1, 'PROMPTER', Icons.subject_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

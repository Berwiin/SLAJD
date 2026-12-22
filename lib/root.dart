import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'desktop.dart';
import 'i18n.dart';
import 'panel_home.dart';
import 'prompter_home.dart';
import 'ui.dart';

/// Hlavni obrazovka: logo, prepinac PANEL / PROMPTER a obsah vybraneho rezimu.
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> with DesktopKeys {
  @override
  Map<LogicalKeyboardKey, VoidCallback> get desktopKeys => {
        LogicalKeyboardKey.digit1: () => _select(0),
        LogicalKeyboardKey.digit2: () => _select(1),
      };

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

  Widget _pages() => IndexedStack(
        index: _tab,
        sizing: StackFit.expand,
        children: [
          // Skryta zalozka nebezi, at zbytecne nezere baterku.
          TickerMode(enabled: _tab == 0, child: const PanelHome()),
          TickerMode(enabled: _tab == 1, child: const PrompterHome()),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DesktopRail(tab: _tab, onSelect: _select, onLanguage: I18n.set),
            Expanded(child: _pages()),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
              child: Column(
            children: [
              _header(),
              Expanded(
                child: _pages(),
              ),
            ],
          )),
        ),
      ),
    );
  }

  void _pickLanguage() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kCard,
      builder: (ctx) {
        Widget row(AppLang l, String title, [String? sub]) => ListTile(
              title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15)),
              subtitle: sub == null ? null : Text(sub, style: const TextStyle(color: Colors.white38, fontSize: 12)),
              trailing: I18n.setting.value == l ? const Icon(Icons.check_rounded, color: kAmber) : null,
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(ctx).pop();
                I18n.set(l);
              },
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text(tr('Jazyk'), style: const TextStyle(color: kAmber, fontSize: 13, letterSpacing: 1.5)),
              row(AppLang.auto, tr('Automaticky'), tr('Podle jazyka systému')),
              row(AppLang.cs, 'Čeština'),
              row(AppLang.en, 'English'),
            ],
          ),
        );
      },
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
          IconButton(
            tooltip: tr('Jazyk'),
            visualDensity: VisualDensity.compact,
            onPressed: _pickLanguage,
            icon: const Icon(Icons.language_rounded, size: 20, color: Colors.white38),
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

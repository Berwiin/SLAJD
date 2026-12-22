import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n.dart';
import 'models.dart';
import 'ui.dart';

/// Ulozeni aktualniho nastaveni a seznamu ulozenych textu.
class Store {
  static const _kCurrent = 'current';
  static const _kSaved = 'saved';
  static const _kSeeded = 'seeded';

  static Future<SignConfig> loadCurrent() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_kCurrent);
    if (s == null) return const SignConfig();
    try {
      return SignConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return const SignConfig();
    }
  }

  static Future<void> saveCurrent(SignConfig c) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kCurrent, jsonEncode(c.toJson()));
  }

  static Future<List<SignConfig>> loadSaved() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_kSeeded) != true) {
      await p.setBool(_kSeeded, true);
      final en = I18n.isEn;
      final seed = [
        const SignConfig(text: 'SLAJD'),
        SignConfig(
          text: en ? 'CITY CENTRE\nVIA MAIN STATION' : 'BÍLÁ HORA\nPŘES MALOSTRANSKOU',
          prefix: '22',
          font: 'jersey10',
          rows: 14,
          mode: DisplayMode.alternate,
          transition: Transition.up,
          hold: 3,
        ),
        SignConfig(
          text: en ? 'NOT IN SERVICE' : 'MIMO PROVOZ',
          font: 'micro5',
          color: 'yellow',
          style: PanelStyle.flipDot,
          rows: 12,
          upper: true,
          centerIfFits: true,
          worn: true,
        ),
        SignConfig(
            text: en ? 'It is {time}, {day} {date}' : 'Je {čas}, {den} {datum}',
            font: 'vt323',
            color: 'green',
            rows: 18),
        const SignConfig(text: 'Martin', font: 'chakra', style: PanelStyle.smooth, color: 'cyan', speed: 22),
      ];
      await saveAll(seed);
      return seed;
    }
    final list = p.getStringList(_kSaved) ?? const [];
    final out = <SignConfig>[];
    for (final s in list) {
      try {
        out.add(SignConfig.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> saveAll(List<SignConfig> list) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_kSaved, [for (final c in list) jsonEncode(c.toJson())]);
  }
}

/// Jas a zhasinani displeje (Swift kod v AppDelegate).
class NativeScreen {
  /// Cela obrazovka na pocitaci (na telefonu ji resi SystemChrome).
  static Future<void> fullscreen(bool on) async {
    if (!isDesktop) return;
    try {
      await _ch.invokeMethod('fullscreen', on);
    } catch (_) {}
  }

  static const _ch = MethodChannel('slajd/screen');

  static Future<void> keepAwake(bool on) async {
    try {
      await _ch.invokeMethod('keepAwake', on);
    } catch (_) {}
  }

  static Future<void> maxBrightness(bool on) async {
    try {
      await _ch.invokeMethod('maxBrightness', on);
    } catch (_) {}
  }
}

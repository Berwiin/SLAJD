import 'dart:convert';
// ignore: unnecessary_import
import 'dart:ui' show FontVariation;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fonts.dart';
import 'i18n.dart';

/// Jeden text pro teleprompter.
class Script {
  final String id;
  final String title;
  final String body;
  final int updated;

  const Script({required this.id, required this.title, required this.body, required this.updated});

  factory Script.create({String title = '', String body = ''}) => Script(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        body: body,
        updated: DateTime.now().millisecondsSinceEpoch,
      );

  /// Nazev pro seznam: zadany nazev, jinak prvni radek textu.
  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final first = body.trim().split('\n').first.trim();
    if (first.isEmpty) return tr('Bez názvu');
    return first.length > 42 ? '${first.substring(0, 42)}…' : first;
  }

  int get words => countSpokenWords(body);

  Script copyWith({String? title, String? body}) => Script(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        updated: DateTime.now().millisecondsSinceEpoch,
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'updated': updated};

  factory Script.fromJson(Map<String, dynamic> j) => Script(
        id: j['id'] is String ? j['id'] as String : DateTime.now().microsecondsSinceEpoch.toString(),
        title: j['title'] is String ? j['title'] as String : '',
        body: j['body'] is String ? j['body'] as String : '',
        updated: j['updated'] is int ? j['updated'] as int : 0,
      );
}

final RegExp kBracketRe = RegExp(r'\[([^\]\n]*)\]');
final RegExp _wordRe = RegExp(r'[\p{L}\p{N}]+', unicode: true);

bool isPauseMarker(String inner) {
  final t = inner.trim().toUpperCase();
  return t == 'PAUZA' || t == 'STOP' || t == 'PAUSE';
}

/// Pocet slov, ktera se ctou nahlas (bez poznamek v hranatych zavorkach).
int countSpokenWords(String text) {
  final spoken = text.replaceAll(kBracketRe, ' ');
  return _wordRe.allMatches(spoken).length;
}

String formatDuration(double seconds) {
  if (seconds.isNaN || seconds.isInfinite || seconds < 0) seconds = 0;
  final s = seconds.round();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  final ss = sec.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}

/// Barevne schema textu a pozadi.
class PrompterScheme {
  final String id;
  final String name;
  final Color fg;
  final Color bg;
  final Color note;
  const PrompterScheme(this.id, this.name, this.fg, this.bg, this.note);
}

const List<PrompterScheme> kSchemes = [
  PrompterScheme('white', 'Bílá na černé', Color(0xFFFFFFFF), Color(0xFF000000), Color(0xFF59C8FF)),
  PrompterScheme('yellow', 'Žlutá na černé', Color(0xFFFFE135), Color(0xFF000000), Color(0xFF59C8FF)),
  PrompterScheme('amber', 'Jantarová', Color(0xFFFFA21F), Color(0xFF000000), Color(0xFF59C8FF)),
  PrompterScheme('green', 'Zelená', Color(0xFF52FF6E), Color(0xFF000000), Color(0xFFFFC14D)),
  PrompterScheme('cyan', 'Tyrkysová', Color(0xFF5CF2FF), Color(0xFF000000), Color(0xFFFFC14D)),
  PrompterScheme('paper', 'Černá na bílé', Color(0xFF111111), Color(0xFFF7F5EF), Color(0xFF0A6FD6)),
];

PrompterScheme schemeById(String id) => kSchemes.firstWhere((s) => s.id == id, orElse: () => kSchemes.first);

/// Pisma vhodna pro cteni.
const List<String> kPrompterFonts = [
  'system',
  'chakra',
  'oxanium',
  'tomorrow',
  'rajdhani',
  'jetbrains',
  'spacemono',
  'vt323',
];

/// Systemove pismo: SF Pro na iPhonu a Macu, Segoe UI na Windows, Roboto na Androidu.
String get kSystemFont => switch (defaultTargetPlatform) {
      TargetPlatform.windows => 'Segoe UI',
      TargetPlatform.android => 'Roboto',
      _ => 'CupertinoSystemDisplay',
    };

String prompterFontName(String id) => id == 'system' ? tr('Systémové') : fontById(id).name;

/// 0 = bez zrcadleni, 1 = vodorovne (sklo), 2 = svisle (sklo, telefon otoceny),
/// 3 = otoceni o 180 stupnu bez zrcadleni.
const List<String> kMirrorNames = ['Bez', 'Vodorovně', 'Svisle', 'Otočit'];

class PrompterSettings {
  final String font;
  final double fontSize;
  final double lineHeight;

  /// Okraje vlevo a vpravo jako zlomek sirky.
  final double margin;
  final bool center;
  final bool bold;
  final bool upper;
  final String scheme;
  final int mirror;
  final bool marker;

  /// Poloha ctecí linky od horniho okraje (zlomek vysky).
  final double markerPos;
  final bool fade;
  final int countdown;

  /// Rychlost ve slovech za minutu.
  final double wpm;
  final bool landscape;
  final bool showTime;
  final bool maxBrightness;
  final bool autoPause;
  final bool loop;

  const PrompterSettings({
    this.font = 'system',
    this.fontSize = 52,
    this.lineHeight = 1.3,
    this.margin = 0.06,
    this.center = false,
    this.bold = true,
    this.upper = false,
    this.scheme = 'white',
    this.mirror = 0,
    this.marker = true,
    this.markerPos = 0.3,
    this.fade = true,
    this.countdown = 3,
    this.wpm = 140,
    this.landscape = true,
    this.showTime = true,
    this.maxBrightness = true,
    this.autoPause = true,
    this.loop = false,
  });

  bool get flipX => mirror == 1 || mirror == 3;
  bool get flipY => mirror == 2 || mirror == 3;
  PrompterScheme get colors => schemeById(scheme);

  /// Nastaveni pro teleprompter se sklem.
  PrompterSettings glassPreset() => copyWith(
        mirror: 1,
        scheme: scheme == 'paper' ? 'white' : scheme,
        marker: true,
        fade: true,
        maxBrightness: true,
        bold: true,
      );

  TextStyle baseStyle() {
    final spec = font == 'system' ? null : fontById(font);
    final variations = spec?.variations.map((v) {
      if (v.axis == 'wght') return FontVariation('wght', bold ? 800 : 480);
      return v;
    }).toList();
    return TextStyle(
      // Systemove pismo iPhonu (SF Pro).
      fontFamily: spec?.family ?? kSystemFont,
      fontSize: fontSize,
      height: lineHeight,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontVariations: variations,
      color: colors.fg,
    );
  }

  PrompterSettings copyWith({
    String? font,
    double? fontSize,
    double? lineHeight,
    double? margin,
    bool? center,
    bool? bold,
    bool? upper,
    String? scheme,
    int? mirror,
    bool? marker,
    double? markerPos,
    bool? fade,
    int? countdown,
    double? wpm,
    bool? landscape,
    bool? showTime,
    bool? maxBrightness,
    bool? autoPause,
    bool? loop,
  }) {
    return PrompterSettings(
      font: font ?? this.font,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      margin: margin ?? this.margin,
      center: center ?? this.center,
      bold: bold ?? this.bold,
      upper: upper ?? this.upper,
      scheme: scheme ?? this.scheme,
      mirror: mirror ?? this.mirror,
      marker: marker ?? this.marker,
      markerPos: markerPos ?? this.markerPos,
      fade: fade ?? this.fade,
      countdown: countdown ?? this.countdown,
      wpm: wpm ?? this.wpm,
      landscape: landscape ?? this.landscape,
      showTime: showTime ?? this.showTime,
      maxBrightness: maxBrightness ?? this.maxBrightness,
      autoPause: autoPause ?? this.autoPause,
      loop: loop ?? this.loop,
    );
  }

  Map<String, dynamic> toJson() => {
        'font': font,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'margin': margin,
        'center': center,
        'bold': bold,
        'upper': upper,
        'scheme': scheme,
        'mirror': mirror,
        'marker': marker,
        'markerPos': markerPos,
        'fade': fade,
        'countdown': countdown,
        'wpm': wpm,
        'landscape': landscape,
        'showTime': showTime,
        'maxBrightness': maxBrightness,
        'autoPause': autoPause,
        'loop': loop,
      };

  factory PrompterSettings.fromJson(Map<String, dynamic> j) {
    const d = PrompterSettings();
    T pick<T>(String k, T def) {
      final v = j[k];
      return v is T ? v : def;
    }

    double dbl(String k, double def, double lo, double hi) {
      final v = j[k];
      return v is num ? v.toDouble().clamp(lo, hi) : def;
    }

    int integer(String k, int def, int lo, int hi) {
      final v = j[k];
      return v is num ? v.toInt().clamp(lo, hi) : def;
    }

    final font = pick('font', d.font);
    return PrompterSettings(
      font: kPrompterFonts.contains(font) ? font : d.font,
      fontSize: dbl('fontSize', d.fontSize, 20, 160),
      lineHeight: dbl('lineHeight', d.lineHeight, 1.0, 2.2),
      margin: dbl('margin', d.margin, 0, 0.3),
      center: pick('center', d.center),
      bold: pick('bold', d.bold),
      upper: pick('upper', d.upper),
      scheme: pick('scheme', d.scheme),
      mirror: integer('mirror', d.mirror, 0, 3),
      marker: pick('marker', d.marker),
      markerPos: dbl('markerPos', d.markerPos, 0.1, 0.7),
      fade: pick('fade', d.fade),
      countdown: integer('countdown', d.countdown, 0, 10),
      wpm: dbl('wpm', d.wpm, 40, 320),
      landscape: pick('landscape', d.landscape),
      showTime: pick('showTime', d.showTime),
      maxBrightness: pick('maxBrightness', d.maxBrightness),
      autoPause: pick('autoPause', d.autoPause),
      loop: pick('loop', d.loop),
    );
  }
}

const String kDemoScript = '''Vítej v teleprompteru SLAJD.

Text se posouvá sám a ty čteš u šipky vlevo. Rychlost se nastavuje ve slovech za minutu, takže když zvětšíš písmo, tempo čtení zůstane stejné.

[Tohle je poznámka v hranatých závorkách. Má jinou barvu a nepočítá se do délky.]

Klepnutím text zastavíš a zase pustíš. Tažením prstem ho posuneš ručně, dvěma prsty změníš velikost písma.

Když napíšeš značku pauzy, text se na ní sám zastaví.

[PAUZA]

Pro teleprompter se sklem zapni zrcadlení. Telefon leží displejem nahoru pod sklem a v odrazu je text zase správně.

Hodně štěstí při natáčení!''';

const String kDemoScriptEn = '''Welcome to the SLAJD teleprompter.

The text moves by itself and you read at the arrow on the left. Speed is set in words per minute, so when you make the font bigger, your reading pace stays the same.

[This is a note in square brackets. It has a different colour and does not count towards the length.]

Tap to stop the text and tap again to continue. Drag with a finger to move it by hand, use two fingers to change the font size.

When you write a pause marker, the text stops there by itself.

[PAUSE]

For a teleprompter with glass, turn on mirroring. The phone lies screen up under the glass and the text reads correctly in the reflection.

Good luck with filming!''';

/// Ukazka v jazyce aplikace, na pocitaci s ovladanim klavesnici.
String demoScript() {
  final en = I18n.isEn;
  final t = en ? kDemoScriptEn : kDemoScript;
  if (defaultTargetPlatform != TargetPlatform.macOS && defaultTargetPlatform != TargetPlatform.windows) return t;
  final p = t.split('\n\n');
  for (var i = 0; i < p.length; i++) {
    if (p[i].startsWith('Klepnutím') || p[i].startsWith('Tap to')) {
      p[i] = en
          ? 'Press space to stop the text and again to continue. Up and down arrows move it, left and right arrows change the speed.'
          : 'Mezerníkem text zastavíš a zase pustíš. Šipkami nahoru a dolů ho posuneš, vlevo a vpravo změníš rychlost.';
    } else if (p[i].startsWith('Pro teleprompter') || p[i].startsWith('For a teleprompter')) {
      p[i] = en
          ? 'For a teleprompter with glass, turn on mirroring. The text then reads correctly in the reflection.'
          : 'Pro teleprompter se sklem zapni zrcadlení. V odrazu je text zase správně.';
    }
  }
  return p.join('\n\n');
}

class PrompterStore {
  static const _kScripts = 'scripts';
  static const _kSettings = 'prompter';
  static const _kSelected = 'prompterSelected';
  static const _kSeeded = 'prompterSeeded';

  static Future<List<Script>> loadScripts() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_kSeeded) != true) {
      await p.setBool(_kSeeded, true);
      final demo = [Script.create(title: tr('Ukázka'), body: demoScript())];
      await saveScripts(demo);
      return demo;
    }
    final raw = p.getString(_kScripts);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [for (final e in list) Script.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveScripts(List<Script> list) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kScripts, jsonEncode([for (final s in list) s.toJson()]));
  }

  static Future<PrompterSettings> loadSettings() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kSettings);
    if (raw == null) return const PrompterSettings();
    try {
      return PrompterSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PrompterSettings();
    }
  }

  static Future<void> saveSettings(PrompterSettings s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kSettings, jsonEncode(s.toJson()));
  }

  static Future<String?> loadSelected() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kSelected);
  }

  static Future<void> saveSelected(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kSelected, id);
  }
}

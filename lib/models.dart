import 'package:flutter/painting.dart';

import 'i18n.dart';

enum PanelStyle { ledRound, ledSquare, flipDot, smooth }

enum GapMode { full, half, short }

/// Jizda = text projizdi pres panel. Stridani = zpravy se stridaji jedna po druhe.
enum DisplayMode { scroll, alternate }

/// Jak se nova zprava objevi v rezimu stridani.
enum Transition { cut, up, down, wipe }

const Map<PanelStyle, String> kStyleNames = {
  PanelStyle.ledRound: 'Kulaté LED',
  PanelStyle.ledSquare: 'Čtvercové LED',
  PanelStyle.flipDot: 'Překlápěcí body',
  PanelStyle.smooth: 'Hladký text',
};

const Map<Transition, String> kTransitionNames = {
  Transition.cut: 'Hned',
  Transition.up: 'Zdola',
  Transition.down: 'Shora',
  Transition.wipe: 'Odkrytí',
};

class PanelColor {
  final String id;
  final String name;
  final Color color;
  const PanelColor(this.id, this.name, this.color);
}

const String kRainbow = 'rainbow';
const String kCustom = 'custom';

const List<PanelColor> kColors = [
  PanelColor('amber', 'Oranžová', Color(0xFFFFA21F)),
  PanelColor('yellow', 'Žlutá', Color(0xFFFFE135)),
  PanelColor('red', 'Červená', Color(0xFFFF2B1C)),
  PanelColor('green', 'Zelená', Color(0xFF3DFF5A)),
  PanelColor('cyan', 'Tyrkysová', Color(0xFF2FF3FF)),
  PanelColor('blue', 'Modrá', Color(0xFF3A8BFF)),
  PanelColor('pink', 'Růžová', Color(0xFFFF4FD8)),
  PanelColor('white', 'Bílá', Color(0xFFF4F4F0)),
  PanelColor(kRainbow, 'Duha', Color(0xFFFFFFFF)),
  PanelColor(kCustom, 'Vlastní', Color(0xFFFFFFFF)),
];

PanelColor colorById(String id) => kColors.firstWhere((c) => c.id == id, orElse: () => kColors.first);

const List<String> kWeekdays = ['pondělí', 'úterý', 'středa', 'čtvrtek', 'pátek', 'sobota', 'neděle'];

const List<String> kWeekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const List<String> kMonthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

// Ceske i anglicke znacky funguji v obou jazycich.
final RegExp _tokenRe = RegExp(r'\{(čas|cas|time)(:s)?\}|\{(datum|date)\}|\{(den|day)\}', caseSensitive: false);

String _two(int n) => n.toString().padLeft(2, '0');

/// Nahradi {čas}, {čas:s}, {datum} a {den} aktualnimi hodnotami.
String expandTokens(String s, DateTime now) {
  if (!s.contains('{')) return s;
  return s.replaceAllMapped(_tokenRe, (m) {
    final en = I18n.isEn;
    if (m[3] != null) {
      return en ? '${now.day} ${kMonthsEn[now.month - 1]} ${now.year}' : '${now.day}. ${now.month}. ${now.year}';
    }
    if (m[4] != null) return (en ? kWeekdaysEn : kWeekdays)[now.weekday - 1];
    final hm = '${now.hour}:${_two(now.minute)}';
    return m[2] != null ? '$hm:${_two(now.second)}' : hm;
  });
}

bool hasSecondsToken(String s) => s.contains(':s}') || s.contains(':S}');
bool hasTokens(String s) => _tokenRe.hasMatch(s);

class SignConfig {
  /// Kazdy radek je samostatna zprava.
  final String text;

  /// Pevny text vlevo, napr. cislo linky. Nejezdi.
  final String prefix;
  final String font;
  final PanelStyle style;
  final String color;

  /// Odstin vlastni barvy (0 az 360).
  final double hue;

  /// Vyska panelu v bodech (LED rezimy).
  final int rows;

  /// Mezera mezi pismeny v bodech.
  final int spacing;
  final bool upper;
  final bool glow;

  /// Rychlost v bodech za sekundu.
  final double speed;
  final bool toLeft;
  final GapMode gap;
  final DisplayMode mode;

  /// Jak dlouho stoji jedna zprava v rezimu stridani (sekundy).
  final double hold;
  final Transition transition;

  /// 0 = neblika, 1 = pomalu, 2 = rychle.
  final int blink;
  final bool centerIfFits;
  final bool mirror;
  final bool maxBrightness;

  /// Svitici a zhasnute body se prohodi.
  final bool invert;

  /// Par mrtvych bodu a nestejny jas, jako u stareho panelu.
  final bool worn;

  /// Jas bodu 0.2 az 1.
  final double dim;

  const SignConfig({
    this.text = 'SLAJD',
    this.prefix = '',
    this.font = 'jersey10',
    this.style = PanelStyle.ledRound,
    this.color = 'amber',
    this.hue = 200,
    this.rows = 16,
    this.spacing = 0,
    this.upper = false,
    this.glow = true,
    this.speed = 16,
    this.toLeft = true,
    this.gap = GapMode.full,
    this.mode = DisplayMode.scroll,
    this.hold = 3,
    this.transition = Transition.up,
    this.blink = 0,
    this.centerIfFits = false,
    this.mirror = false,
    this.maxBrightness = true,
    this.invert = false,
    this.worn = false,
    this.dim = 1,
  });

  String _case(String s) => upper ? s.toUpperCase() : s;

  /// Zpravy k zobrazeni (radky textu s nahrazenym casem a datem).
  List<String> messagesAt(DateTime now) {
    final out = <String>[];
    for (final line in text.split('\n')) {
      final t = line.trim();
      if (t.isNotEmpty) out.add(_case(expandTokens(t, now)));
    }
    return out;
  }

  String prefixAt(DateTime now) => _case(expandTokens(prefix.trim(), now));

  bool get isDots => style != PanelStyle.smooth;
  bool get usesTokens => hasTokens(text) || hasTokens(prefix);
  bool get usesSeconds => hasSecondsToken(text) || hasSecondsToken(prefix);

  Color get baseColor {
    if (color == kCustom) return HSVColor.fromAHSV(1, hue % 360, 0.9, 1).toColor();
    return colorById(color).color;
  }

  SignConfig copyWith({
    String? text,
    String? prefix,
    String? font,
    PanelStyle? style,
    String? color,
    double? hue,
    int? rows,
    int? spacing,
    bool? upper,
    bool? glow,
    double? speed,
    bool? toLeft,
    GapMode? gap,
    DisplayMode? mode,
    double? hold,
    Transition? transition,
    int? blink,
    bool? centerIfFits,
    bool? mirror,
    bool? maxBrightness,
    bool? invert,
    bool? worn,
    double? dim,
  }) {
    return SignConfig(
      text: text ?? this.text,
      prefix: prefix ?? this.prefix,
      font: font ?? this.font,
      style: style ?? this.style,
      color: color ?? this.color,
      hue: hue ?? this.hue,
      rows: rows ?? this.rows,
      spacing: spacing ?? this.spacing,
      upper: upper ?? this.upper,
      glow: glow ?? this.glow,
      speed: speed ?? this.speed,
      toLeft: toLeft ?? this.toLeft,
      gap: gap ?? this.gap,
      mode: mode ?? this.mode,
      hold: hold ?? this.hold,
      transition: transition ?? this.transition,
      blink: blink ?? this.blink,
      centerIfFits: centerIfFits ?? this.centerIfFits,
      mirror: mirror ?? this.mirror,
      maxBrightness: maxBrightness ?? this.maxBrightness,
      invert: invert ?? this.invert,
      worn: worn ?? this.worn,
      dim: dim ?? this.dim,
    );
  }

  Map<String, dynamic> toJson() => {
        'text': text,
        'prefix': prefix,
        'font': font,
        'style': style.name,
        'color': color,
        'hue': hue,
        'rows': rows,
        'spacing': spacing,
        'upper': upper,
        'glow': glow,
        'speed': speed,
        'toLeft': toLeft,
        'gap': gap.name,
        'mode': mode.name,
        'hold': hold,
        'transition': transition.name,
        'blink': blink,
        'centerIfFits': centerIfFits,
        'mirror': mirror,
        'maxBrightness': maxBrightness,
        'invert': invert,
        'worn': worn,
        'dim': dim,
      };

  factory SignConfig.fromJson(Map<String, dynamic> j) {
    const d = SignConfig();
    T pick<T>(String k, T def) {
      final v = j[k];
      return v is T ? v : def;
    }

    double num_(String k, double def, double lo, double hi) {
      final v = j[k];
      return v is num ? v.toDouble().clamp(lo, hi) : def;
    }

    int int_(String k, int def, int lo, int hi) {
      final v = j[k];
      return v is num ? v.toInt().clamp(lo, hi) : def;
    }

    E en<E extends Enum>(List<E> values, String k, E def) =>
        values.firstWhere((e) => e.name == j[k], orElse: () => def);

    return SignConfig(
      text: pick('text', d.text),
      prefix: pick('prefix', d.prefix),
      font: pick('font', d.font),
      style: en(PanelStyle.values, 'style', d.style),
      color: pick('color', d.color),
      hue: num_('hue', d.hue, 0, 360),
      rows: int_('rows', d.rows, 5, 64),
      spacing: int_('spacing', d.spacing, 0, 6),
      upper: pick('upper', d.upper),
      glow: pick('glow', d.glow),
      speed: num_('speed', d.speed, 1, 80),
      toLeft: pick('toLeft', d.toLeft),
      gap: en(GapMode.values, 'gap', d.gap),
      mode: en(DisplayMode.values, 'mode', d.mode),
      hold: num_('hold', d.hold, 0.5, 15),
      transition: en(Transition.values, 'transition', d.transition),
      blink: int_('blink', d.blink, 0, 2),
      centerIfFits: pick('centerIfFits', d.centerIfFits),
      mirror: pick('mirror', d.mirror),
      maxBrightness: pick('maxBrightness', d.maxBrightness),
      invert: pick('invert', d.invert),
      worn: pick('worn', d.worn),
      dim: num_('dim', d.dim, 0.2, 1),
    );
  }
}

// ignore: unnecessary_import
import 'dart:ui' show FontVariation;

import 'package:flutter/painting.dart';

/// Jedno pismo v nabidce.
class FontSpec {
  final String id;
  final String name;
  final String family;

  /// 'led' = pixelova a bodova pisma, 'tech' = technicka pisma.
  final String group;

  /// Velikost pisma, pri ktere ma jeden pixel navrhu presne 1 px.
  /// Jen u pixelovych pisem, ty se pak skaluji po celych nasobcich
  /// a na LED panelu vychazi ostre. U ostatnich null.
  final double? pxEm;

  final List<FontVariation> variations;

  /// Kratky popis v nabidce.
  final String hint;

  const FontSpec({
    required this.id,
    required this.name,
    required this.family,
    required this.group,
    this.pxEm,
    this.variations = const [],
    this.hint = '',
  });

  bool get isPixel => pxEm != null;

  TextStyle style(double size, {double spacing = 0, Paint? foreground, Color? color}) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      letterSpacing: spacing,
      height: 1.0,
      fontVariations: variations,
      foreground: foreground,
      color: foreground == null ? (color ?? const Color(0xFFFFFFFF)) : null,
    );
  }
}

const List<FontSpec> kFonts = [
  // Pixelova pisma: na LED panelu vypadaji jako tabule v autobusu nebo tramvaji.
  FontSpec(id: 'jersey10', name: 'Jersey 10', family: 'Jersey10', group: 'led', pxEm: 1400 / 75, hint: 'Tramvaj'),
  FontSpec(id: 'micro5', name: 'Micro 5', family: 'Micro5', group: 'led', pxEm: 11, hint: 'Autobus, úzké'),
  FontSpec(id: 'jersey15', name: 'Jersey 15', family: 'Jersey15', group: 'led', pxEm: 27, hint: 'Vysoké'),
  FontSpec(id: 'vt323', name: 'VT323', family: 'VT323', group: 'led', pxEm: 12.5, hint: 'Terminál'),
  FontSpec(id: 'pressstart', name: 'Press Start', family: 'PressStart2P', group: 'led', pxEm: 8, hint: 'Tučné 8 bit'),
  FontSpec(
      id: 'pixelify',
      name: 'Pixelify',
      family: 'PixelifySans',
      group: 'led',
      pxEm: 1000 / 90,
      hint: 'Měkké pixely',
      variations: [FontVariation('wght', 700)]),
  FontSpec(id: 'bytesized', name: 'Bytesized', family: 'Bytesized', group: 'led', pxEm: 8, hint: 'Drobné'),
  FontSpec(
      id: 'doto',
      name: 'Doto',
      family: 'Doto',
      group: 'led',
      hint: 'Body, hladký režim',
      variations: [FontVariation('wght', 900), FontVariation('ROND', 100)]),
  FontSpec(
      id: 'handjet',
      name: 'Handjet',
      family: 'Handjet',
      group: 'led',
      hint: 'Mozaika',
      variations: [FontVariation('wght', 600)]),

  // Technicka pisma.
  FontSpec(id: 'chakra', name: 'Chakra Petch', family: 'ChakraPetch', group: 'tech', hint: 'Hranaté'),
  FontSpec(
      id: 'oxanium',
      name: 'Oxanium',
      family: 'Oxanium',
      group: 'tech',
      hint: 'Displej',
      variations: [FontVariation('wght', 750)]),
  FontSpec(id: 'michroma', name: 'Michroma', family: 'Michroma', group: 'tech', hint: 'Široké'),
  FontSpec(id: 'rajdhani', name: 'Rajdhani', family: 'Rajdhani', group: 'tech', hint: 'Úzké'),
  FontSpec(id: 'tomorrow', name: 'Tomorrow', family: 'Tomorrow', group: 'tech', hint: 'Panel'),
  FontSpec(
      id: 'jetbrains',
      name: 'JetBrains Mono',
      family: 'JetBrainsMono',
      group: 'tech',
      hint: 'Kód',
      variations: [FontVariation('wght', 800)]),
  FontSpec(id: 'spacemono', name: 'Space Mono', family: 'SpaceMono', group: 'tech', hint: 'Strojové'),
  FontSpec(
      id: 'stencil',
      name: 'Stencil',
      family: 'BigShouldersStencil',
      group: 'tech',
      hint: 'Šablona',
      variations: [FontVariation('wght', 800), FontVariation('opsz', 72)]),
];

FontSpec fontById(String id) => kFonts.firstWhere((f) => f.id == id, orElse: () => kFonts.first);

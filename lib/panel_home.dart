import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fonts.dart';
import 'models.dart';
import 'panel.dart';
import 'player.dart';
import 'saved.dart';
import 'store.dart';
import 'ui.dart';

/// Zalozka PANEL: nastaveni jezdiciho textu.
class PanelHome extends StatefulWidget {
  const PanelHome({super.key});

  @override
  State<PanelHome> createState() => _PanelHomeState();
}

class _PanelHomeState extends State<PanelHome> {
  SignConfig _cfg = const SignConfig();
  final _text = TextEditingController();
  final _prefix = TextEditingController();
  Timer? _saveTimer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Store.loadCurrent().then((c) {
      if (!mounted) return;
      setState(() {
        _apply(c);
        _loaded = true;
      });
    });
  }

  void _apply(SignConfig c) {
    _cfg = c;
    _text.text = c.text;
    _prefix.text = c.prefix;
  }

  void _set(SignConfig c) {
    setState(() => _cfg = c);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () => Store.saveCurrent(_cfg));
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _text.dispose();
    _prefix.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    final result = await Navigator.of(context).push<SignConfig>(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => PlayerPage(config: _cfg),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (result != null && mounted) _set(result);
  }

  Future<void> _save() async {
    final list = await Store.loadSaved();
    list.insert(0, _cfg);
    await Store.saveAll(list);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Uloženo do seznamu'), duration: Duration(seconds: 1)),
    );
  }

  Future<void> _openSaved() async {
    final r = await Navigator.of(context).push<SavedChoice>(
      MaterialPageRoute(builder: (_) => const SavedPage()),
    );
    if (r == null || !mounted) return;
    setState(() => _apply(r.config));
    _set(r.config);
    if (r.play) _play();
  }

  void _insert(String s) {
    insertAtCursor(_text, s);
    _set(_cfg.copyWith(text: _text.text));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final ratio = mq.size.longestSide / mq.size.shortestSide;
    return Column(
      children: [
        Expanded(
          child: !_loaded
              ? const SizedBox()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _preview(ratio),
                    const SizedBox(height: 18),
                    _textFields(),
                    Section(title: 'PÍSMO', children: [_fontPicker()]),
                    Section(title: 'VZHLED', children: _lookControls()),
                    Section(title: 'POHYB', children: _motionControls()),
                    Section(title: 'OBRAZOVKA', children: _screenControls()),
                  ],
                ),
        ),
        BottomBar(children: [
          SquareButton(icon: Icons.list_rounded, onPressed: _openSaved, tooltip: 'Uložené'),
          const SizedBox(width: 10),
          SquareButton(icon: Icons.bookmark_add_outlined, onPressed: _save, tooltip: 'Uložit'),
          const SizedBox(width: 10),
          Expanded(child: PlayButton(onPressed: _play)),
        ]),
      ],
    );
  }

  // ------------------------------------------------------------------ casti

  Widget _preview(double ratio) {
    return GestureDetector(
      onTap: _play,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1C21),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2E323A)),
          boxShadow: const [BoxShadow(color: Colors.black, blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: AspectRatio(
            aspectRatio: ratio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SignPanel(config: _cfg),
                Positioned(
                  right: 8,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fullscreen, size: 14, color: Colors.white70),
                        SizedBox(width: 4),
                        Text('NÁHLED', style: TextStyle(fontSize: 10, color: Colors.white70, letterSpacing: 1)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _textFields() {
    final lines = _cfg.text.split('\n').where((l) => l.trim().isNotEmpty).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          maxLength: 400,
          minLines: 1,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldDecoration(
            'Text',
            suffix: _text.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, color: Colors.white38),
                    onPressed: () {
                      _text.clear();
                      _set(_cfg.copyWith(text: ''));
                    },
                  ),
          ),
          onChanged: (v) => _set(_cfg.copyWith(text: v)),
        ),
        Hint(lines > 1
            ? '$lines ${lines < 5 ? 'zprávy' : 'zpráv'}. Každý řádek je samostatná zpráva, v Pohybu si vyber Jízdu nebo Střídání.'
            : 'Každý nový řádek je další zpráva. Čas a datum se samy aktualizují.'),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              InsertChip(label: '+ čas', accent: true, onTap: () => _insert('{čas}')),
              InsertChip(label: '+ sekundy', accent: true, onTap: () => _insert('{čas:s}')),
              InsertChip(label: '+ datum', accent: true, onTap: () => _insert('{datum}')),
              InsertChip(label: '+ den', accent: true, onTap: () => _insert('{den}')),
              for (final s in const ['→', '←', '↑', '↓', '★', '♥', '♪', '⚠', '✓', '✕', '☺', '●', '▶', '°', '€'])
                InsertChip(label: s, onTap: () => _insert(s)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _prefix,
          maxLength: 6,
          style: const TextStyle(fontSize: 16, color: Colors.white),
          decoration: fieldDecoration('Pevně vlevo (číslo linky)', hint: 'nepovinné, třeba 22'),
          onChanged: (v) => _set(_cfg.copyWith(prefix: v)),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ pisma

  Widget _fontPicker() {
    Widget group(String title, String g) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FieldLabel(title),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in kFonts.where((f) => f.group == g))
                  FontTile(
                    name: f.name,
                    hint: f.hint,
                    style: f.style(f.isPixel ? (f.pxEm! * 2).clamp(14, 26).toDouble() : 16),
                    selected: _cfg.font == f.id,
                    onTap: () => _set(_cfg.copyWith(font: f.id)),
                  ),
              ],
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        group('Pixely a LED', 'led'),
        const SizedBox(height: 12),
        group('Technická', 'tech'),
      ],
    );
  }

  // ------------------------------------------------------------------ vzhled

  List<Widget> _lookControls() {
    return [
      const FieldLabel('Styl'),
      Pills<PanelStyle>(
        values: PanelStyle.values,
        selected: _cfg.style,
        label: (s) => kStyleNames[s]!.replaceFirst(' ', '\n'),
        onChanged: (s) => _set(_cfg.copyWith(style: s)),
      ),
      const SizedBox(height: 14),
      FieldLabel('Barva', value: colorById(_cfg.color).name),
      SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [for (final c in kColors) _swatch(c)],
        ),
      ),
      if (_cfg.color == kCustom) ...[
        const SizedBox(height: 6),
        _hueSlider(),
      ],
      const SizedBox(height: 10),
      FieldLabel('Jas bodů', value: '${(_cfg.dim * 100).round()} %'),
      Slider(
        min: 0.2,
        max: 1,
        value: _cfg.dim,
        onChanged: (v) => _set(_cfg.copyWith(dim: v)),
      ),
      if (_cfg.isDots) ...[
        FieldLabel('Výška panelu', value: '${_cfg.rows} bodů'),
        Slider(
          min: 7,
          max: 48,
          divisions: 41,
          value: _cfg.rows.toDouble(),
          onChanged: (v) => _set(_cfg.copyWith(rows: v.round())),
        ),
      ],
      FieldLabel('Rozestup písmen', value: '${_cfg.spacing}'),
      Slider(
        min: 0,
        max: 6,
        divisions: 6,
        value: _cfg.spacing.toDouble(),
        onChanged: (v) => _set(_cfg.copyWith(spacing: v.round())),
      ),
      SwitchRow(title: 'Velká písmena', value: _cfg.upper, onChanged: (v) => _set(_cfg.copyWith(upper: v))),
      if (_cfg.style != PanelStyle.flipDot)
        SwitchRow(
            title: 'Záře', sub: 'Světlo kolem bodů', value: _cfg.glow, onChanged: (v) => _set(_cfg.copyWith(glow: v))),
      SwitchRow(
          title: 'Inverze',
          sub: 'Svítí pozadí, písmena jsou tmavá',
          value: _cfg.invert,
          onChanged: (v) => _set(_cfg.copyWith(invert: v))),
      if (_cfg.isDots)
        SwitchRow(
            title: 'Opotřebený panel',
            sub: 'Pár mrtvých bodů a nestejný jas jako ve staré tramvaji',
            value: _cfg.worn,
            onChanged: (v) => _set(_cfg.copyWith(worn: v))),
    ];
  }

  Widget _hueSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 10,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(colors: [
              for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360, 0.9, 1).toColor(),
            ]),
          ),
        ),
        Slider(
          min: 0,
          max: 360,
          value: _cfg.hue.clamp(0, 360).toDouble(),
          activeColor: _cfg.baseColor,
          thumbColor: _cfg.baseColor,
          onChanged: (v) => _set(_cfg.copyWith(hue: v)),
        ),
      ],
    );
  }

  Widget _swatch(PanelColor c) {
    final sel = _cfg.color == c.id;
    Gradient? gradient;
    if (c.id == kRainbow) {
      gradient = const SweepGradient(colors: [
        Color(0xFFFF3B3B),
        Color(0xFFFFD23B),
        Color(0xFF3BFF6B),
        Color(0xFF3BC8FF),
        Color(0xFFB03BFF),
        Color(0xFFFF3B3B),
      ]);
    }
    final isCustom = c.id == kCustom;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        _set(_cfg.copyWith(color: c.id));
      },
      child: Container(
        width: 34,
        height: 34,
        margin: const EdgeInsets.only(right: 10, top: 3, bottom: 3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: gradient == null ? (isCustom ? kCard2 : c.color) : null,
          gradient: gradient,
          border: Border.all(color: sel ? Colors.white : (isCustom ? kLine : Colors.transparent), width: 2.5),
          boxShadow: sel && !isCustom ? [BoxShadow(color: c.color.withValues(alpha: 0.6), blurRadius: 10)] : null,
        ),
        child: isCustom ? const Icon(Icons.tune_rounded, size: 16, color: Colors.white70) : null,
      ),
    );
  }

  // ------------------------------------------------------------------ pohyb

  List<Widget> _motionControls() {
    final alt = _cfg.mode == DisplayMode.alternate;
    return [
      const FieldLabel('Zobrazení'),
      Pills<DisplayMode>(
        values: DisplayMode.values,
        selected: _cfg.mode,
        label: (m) => m == DisplayMode.scroll ? 'Jízda' : 'Střídání zpráv',
        onChanged: (m) => _set(_cfg.copyWith(mode: m)),
      ),
      Hint(alt
          ? 'Zprávy se ukazují jedna po druhé. Dlouhá zpráva, která se nevejde, jednou projede.'
          : 'Text projíždí přes celý panel, víc zpráv jede za sebou.'),
      const FieldLabel('Směr'),
      Pills<bool>(
        values: const [true, false],
        selected: _cfg.toLeft,
        label: (v) => v ? '←  Doleva' : 'Doprava  →',
        onChanged: (v) => _set(_cfg.copyWith(toLeft: v)),
      ),
      const SizedBox(height: 10),
      FieldLabel('Rychlost', value: '${_cfg.speed.round()}'),
      Slider(
        min: 2,
        max: 60,
        value: _cfg.speed.clamp(2, 60).toDouble(),
        onChanged: (v) => _set(_cfg.copyWith(speed: v)),
      ),
      if (alt) ...[
        FieldLabel('Doba zobrazení zprávy', value: '${_cfg.hold.toStringAsFixed(1)} s'),
        Slider(
          min: 0.5,
          max: 10,
          divisions: 19,
          value: _cfg.hold.clamp(0.5, 10).toDouble(),
          onChanged: (v) => _set(_cfg.copyWith(hold: v)),
        ),
        const FieldLabel('Nájezd zprávy'),
        Pills<Transition>(
          values: Transition.values,
          selected: _cfg.transition,
          label: (t) => kTransitionNames[t]!,
          onChanged: (t) => _set(_cfg.copyWith(transition: t)),
        ),
        const SizedBox(height: 14),
      ] else ...[
        const FieldLabel('Mezera před dalším průjezdem'),
        Pills<GapMode>(
          values: GapMode.values,
          selected: _cfg.gap,
          label: (g) => switch (g) {
            GapMode.full => 'Celá šířka',
            GapMode.half => 'Polovina',
            GapMode.short => 'Krátká',
          },
          onChanged: (g) => _set(_cfg.copyWith(gap: g)),
        ),
        const SizedBox(height: 14),
      ],
      const FieldLabel('Blikání'),
      Pills<int>(
        values: const [0, 1, 2],
        selected: _cfg.blink,
        label: (b) => const ['Ne', 'Pomalu', 'Rychle'][b],
        onChanged: (b) => _set(_cfg.copyWith(blink: b)),
      ),
      if (!alt) ...[
        const SizedBox(height: 6),
        SwitchRow(
            title: 'Stát, když se vejde',
            sub: 'Krátký text zůstane uprostřed',
            value: _cfg.centerIfFits,
            onChanged: (v) => _set(_cfg.copyWith(centerIfFits: v))),
      ],
    ];
  }

  List<Widget> _screenControls() {
    return [
      SwitchRow(
          title: 'Maximální jas',
          sub: 'Při přehrávání, pak se jas vrátí',
          value: _cfg.maxBrightness,
          onChanged: (v) => _set(_cfg.copyWith(maxBrightness: v))),
      SwitchRow(
          title: 'Zrcadlit',
          sub: 'Pro čtení v odrazu, třeba ve skle',
          value: _cfg.mirror,
          onChanged: (v) => _set(_cfg.copyWith(mirror: v))),
    ];
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'desktop.dart';
import 'fonts.dart';
import 'models.dart';
import 'panel.dart';
import 'player.dart';
import 'saved.dart';
import 'store.dart';
import 'ui.dart';
import 'i18n.dart';

/// Zalozka PANEL: nastaveni jezdiciho textu.
class PanelHome extends StatefulWidget {
  const PanelHome({super.key});

  @override
  State<PanelHome> createState() => _PanelHomeState();
}

class _PanelHomeState extends State<PanelHome> with DesktopKeys {
  /// Ulozene panely v seznamu vlevo (jen pocitac).
  List<SignConfig> _saved = [];
  SignConfig? _picked;

  @override
  Map<LogicalKeyboardKey, VoidCallback> get desktopKeys => {
        LogicalKeyboardKey.enter: _play,
        LogicalKeyboardKey.numpadEnter: _play,
        LogicalKeyboardKey.keyS: _save,
      };

  SignConfig _cfg = const SignConfig();
  final _text = TextEditingController();
  final _prefix = TextEditingController();
  Timer? _saveTimer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (isDesktop) {
      Store.loadSaved().then((l) {
        if (mounted) setState(() => _saved = l);
      });
    }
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
    setState(() {
      _saved = list;
      _picked = _cfg;
    });
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Uloženo do seznamu')), duration: Duration(seconds: 1)),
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

  void _pick(SignConfig c) {
    setState(() {
      _apply(c);
      _picked = c;
    });
    _set(c);
  }

  void _setSaved(List<SignConfig> l) {
    setState(() => _saved = l);
    Store.saveAll(l);
  }

  void _removeSaved(SignConfig c) {
    final i = _saved.indexWhere((x) => identical(x, c));
    if (i < 0) return;
    _setSaved([..._saved]..removeAt(i));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Smazáno: {t}', {'t': _nameOf(c)})),
        action: SnackBarAction(
          label: tr('VRÁTIT'),
          onPressed: () {
            if (mounted) _setSaved([..._saved]..insert(i.clamp(0, _saved.length), c));
          },
        ),
      ),
    );
  }

  String _nameOf(SignConfig c) {
    final t = [if (c.prefix.isNotEmpty) c.prefix, c.text.replaceAll('\n', ' / ')].join('  ');
    return t.trim().isEmpty ? tr('(prázdné)') : t;
  }

  Widget _desktop(double ratio) {
    return DesktopWorkspace(
      listTitle: tr('Uložené'),
      listActions: [
        MiniButton(icon: Icons.add_rounded, tooltip: tr('Uložit současný panel'), onPressed: _save),
      ],
      list: _saved.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Hint(tr('Zatím nic. Panel uložíš tlačítkem Uložit nahoře.')),
            )
          : ListView.builder(
              itemCount: _saved.length,
              itemBuilder: (_, i) {
                final c = _saved[i];
                return DesktopListRow(
                  key: ObjectKey(c),
                  title: _nameOf(c),
                  subtitle: fontById(c.font).name,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: SizedBox(
                      width: 54,
                      height: 30,
                      child: SignPanel(
                          config: c.copyWith(
                              toLeft: true, gap: GapMode.short, mode: DisplayMode.scroll, blink: 0, glow: false),
                          still: true),
                    ),
                  ),
                  selected: identical(c, _picked),
                  onTap: () => _pick(c),
                  menu: {
                    tr('Spustit'): () {
                      _pick(c);
                      _play();
                    },
                    tr('Smazat'): () => _removeSaved(c),
                  },
                );
              },
            ),
      title: tr('LED panel'),
      tools: [
        ToolButton(
            icon: Icons.bookmark_add_outlined, label: tr('Uložit'), shortcut: shortcutLabel('S'), onPressed: _save),
        ToolButton(
            icon: Icons.play_arrow_rounded,
            label: tr('Spustit'),
            shortcut: '${tr('Celá obrazovka')}  ${shortcutLabel('Enter')}',
            primary: true,
            onPressed: _play),
      ],
      body: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Center(child: _preview(ratio))),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _mainField()),
                const SizedBox(width: 10),
                SizedBox(width: 130, child: _prefixField(tr('Číslo linky'))),
              ],
            ),
            const SizedBox(height: 4),
            _linesHint(),
            Wrap(runSpacing: 6, children: _chips()),
          ],
        ),
      ),
      inspector: [
        Section(title: tr('PÍSMO'), children: [_fontPicker()]),
        Section(title: tr('VZHLED'), children: _lookControls()),
        Section(title: tr('POHYB'), children: _motionControls()),
        Section(title: tr('OBRAZOVKA'), children: _screenControls()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = playScreenSize(context);
    final ratio = screen.longestSide / screen.shortestSide;
    if (isDesktop) return _loaded ? _desktop(ratio) : const SizedBox();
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
                    Section(title: tr('PÍSMO'), children: [_fontPicker()]),
                    Section(title: tr('VZHLED'), children: _lookControls()),
                    Section(title: tr('POHYB'), children: _motionControls()),
                    Section(title: tr('OBRAZOVKA'), children: _screenControls()),
                  ],
                ),
        ),
        BottomBar(children: [
          SquareButton(icon: Icons.list_rounded, onPressed: _openSaved, tooltip: tr('Uložené')),
          const SizedBox(width: 10),
          SquareButton(icon: Icons.bookmark_add_outlined, onPressed: _save, tooltip: tr('Uložit')),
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fullscreen, size: 14, color: Colors.white70),
                        SizedBox(width: 4),
                        Text(tr('NÁHLED'), style: TextStyle(fontSize: 10, color: Colors.white70, letterSpacing: 1)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _mainField(),
        _linesHint(),
        SizedBox(height: 34, child: ListView(scrollDirection: Axis.horizontal, children: _chips())),
        const SizedBox(height: 12),
        _prefixField(tr('Pevně vlevo (číslo linky)')),
      ],
    );
  }

  Widget _mainField() => TextField(
        controller: _text,
        maxLength: 400,
        minLines: 1,
        maxLines: isDesktop ? 3 : 5,
        keyboardType: TextInputType.multiline,
        style: TextStyle(fontSize: isDesktop ? 16 : 20, fontWeight: FontWeight.w700, color: Colors.white),
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldDecoration(
          tr('Text'),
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
      );

  Widget _linesHint() {
    final lines = _cfg.text.split('\n').where((l) => l.trim().isNotEmpty).length;
    return Hint(lines > 1
        ? tr(
            lines < 5
                ? ('{n} zprávy. Každý řádek je samostatná zpráva, v Pohybu si vyber Jízdu nebo Střídání.')
                : ('{n} zpráv. Každý řádek je samostatná zpráva, v Pohybu si vyber Jízdu nebo Střídání.'),
            {'n': lines})
        : tr('Každý nový řádek je další zpráva. Čas a datum se samy aktualizují.'));
  }

  List<Widget> _chips() => [
        InsertChip(label: tr('+ čas'), accent: true, onTap: () => _insert(I18n.isEn ? '{time}' : '{čas}')),
        InsertChip(label: tr('+ sekundy'), accent: true, onTap: () => _insert(I18n.isEn ? '{time:s}' : '{čas:s}')),
        InsertChip(label: tr('+ datum'), accent: true, onTap: () => _insert(I18n.isEn ? '{date}' : '{datum}')),
        InsertChip(label: tr('+ den'), accent: true, onTap: () => _insert(I18n.isEn ? '{day}' : '{den}')),
        for (final s in const ['→', '←', '↑', '↓', '★', '♥', '♪', '⚠', '✓', '✕', '☺', '●', '▶', '°', '€'])
          InsertChip(label: s, onTap: () => _insert(s)),
      ];

  Widget _prefixField(String label) => TextField(
        controller: _prefix,
        maxLength: 6,
        style: const TextStyle(fontSize: 16, color: Colors.white),
        decoration: fieldDecoration(label, hint: isDesktop ? '22' : tr('nepovinné, třeba 22')),
        onChanged: (v) => _set(_cfg.copyWith(prefix: v)),
      );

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
                    hint: tr(f.hint),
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
        group(tr('Pixely a LED'), 'led'),
        const SizedBox(height: 12),
        group(tr('Technická'), 'tech'),
      ],
    );
  }

  // ------------------------------------------------------------------ vzhled

  List<Widget> _lookControls() {
    return [
      FieldLabel(tr('Styl')),
      Pills<PanelStyle>(
        values: PanelStyle.values,
        selected: _cfg.style,
        label: (s) => tr(kStyleNames[s]!).replaceFirst(' ', '\n'),
        onChanged: (s) => _set(_cfg.copyWith(style: s)),
      ),
      const SizedBox(height: 14),
      FieldLabel(tr('Barva'), value: tr(colorById(_cfg.color).name)),
      if (isDesktop)
        Wrap(children: [for (final c in kColors) _swatch(c)])
      else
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
      FieldLabel(tr('Jas bodů'), value: '${(_cfg.dim * 100).round()} %'),
      Slider(
        min: 0.2,
        max: 1,
        value: _cfg.dim,
        onChanged: (v) => _set(_cfg.copyWith(dim: v)),
      ),
      if (_cfg.isDots) ...[
        FieldLabel(tr('Výška panelu'), value: tr('{n} bodů', {'n': _cfg.rows})),
        Slider(
          min: 7,
          max: 48,
          divisions: 41,
          value: _cfg.rows.toDouble(),
          onChanged: (v) => _set(_cfg.copyWith(rows: v.round())),
        ),
      ],
      FieldLabel(tr('Rozestup písmen'), value: '${_cfg.spacing}'),
      Slider(
        min: 0,
        max: 6,
        divisions: 6,
        value: _cfg.spacing.toDouble(),
        onChanged: (v) => _set(_cfg.copyWith(spacing: v.round())),
      ),
      SwitchRow(title: tr('Velká písmena'), value: _cfg.upper, onChanged: (v) => _set(_cfg.copyWith(upper: v))),
      if (_cfg.style != PanelStyle.flipDot)
        SwitchRow(
            title: tr('Záře'),
            sub: tr('Světlo kolem bodů'),
            value: _cfg.glow,
            onChanged: (v) => _set(_cfg.copyWith(glow: v))),
      SwitchRow(
          title: tr('Inverze'),
          sub: tr('Svítí pozadí, písmena jsou tmavá'),
          value: _cfg.invert,
          onChanged: (v) => _set(_cfg.copyWith(invert: v))),
      if (_cfg.isDots)
        SwitchRow(
            title: tr('Opotřebený panel'),
            sub: tr('Pár mrtvých bodů a nestejný jas jako ve staré tramvaji'),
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
      FieldLabel(tr('Zobrazení')),
      Pills<DisplayMode>(
        values: DisplayMode.values,
        selected: _cfg.mode,
        label: (m) => m == DisplayMode.scroll ? tr('Jízda') : tr('Střídání zpráv'),
        onChanged: (m) => _set(_cfg.copyWith(mode: m)),
      ),
      Hint(alt
          ? tr('Zprávy se ukazují jedna po druhé. Dlouhá zpráva, která se nevejde, jednou projede.')
          : tr('Text projíždí přes celý panel, víc zpráv jede za sebou.')),
      FieldLabel(tr('Směr')),
      Pills<bool>(
        values: const [true, false],
        selected: _cfg.toLeft,
        label: (v) => v ? tr('←  Doleva') : tr('Doprava  →'),
        onChanged: (v) => _set(_cfg.copyWith(toLeft: v)),
      ),
      const SizedBox(height: 10),
      FieldLabel(tr('Rychlost'), value: '${_cfg.speed.round()}'),
      Slider(
        min: 2,
        max: 60,
        value: _cfg.speed.clamp(2, 60).toDouble(),
        onChanged: (v) => _set(_cfg.copyWith(speed: v)),
      ),
      if (alt) ...[
        FieldLabel(tr('Doba zobrazení zprávy'), value: '${_cfg.hold.toStringAsFixed(1)} s'),
        Slider(
          min: 0.5,
          max: 10,
          divisions: 19,
          value: _cfg.hold.clamp(0.5, 10).toDouble(),
          onChanged: (v) => _set(_cfg.copyWith(hold: v)),
        ),
        FieldLabel(tr('Nájezd zprávy')),
        Pills<Transition>(
          values: Transition.values,
          selected: _cfg.transition,
          label: (t) => tr(kTransitionNames[t]!),
          onChanged: (t) => _set(_cfg.copyWith(transition: t)),
        ),
        const SizedBox(height: 14),
      ] else ...[
        FieldLabel(tr('Mezera před dalším průjezdem')),
        Pills<GapMode>(
          values: GapMode.values,
          selected: _cfg.gap,
          label: (g) => switch (g) {
            GapMode.full => tr('Celá šířka'),
            GapMode.half => tr('Polovina'),
            GapMode.short => tr('Krátká'),
          },
          onChanged: (g) => _set(_cfg.copyWith(gap: g)),
        ),
        const SizedBox(height: 14),
      ],
      FieldLabel(tr('Blikání')),
      Pills<int>(
        values: const [0, 1, 2],
        selected: _cfg.blink,
        label: (b) => [tr('Ne'), tr('Pomalu'), tr('Rychle')][b],
        onChanged: (b) => _set(_cfg.copyWith(blink: b)),
      ),
      if (!alt) ...[
        const SizedBox(height: 6),
        SwitchRow(
            title: tr('Stát, když se vejde'),
            sub: tr('Krátký text zůstane uprostřed'),
            value: _cfg.centerIfFits,
            onChanged: (v) => _set(_cfg.copyWith(centerIfFits: v))),
      ],
    ];
  }

  List<Widget> _screenControls() {
    return [
      if (!isDesktop)
        SwitchRow(
            title: tr('Maximální jas'),
            sub: tr('Při přehrávání, pak se jas vrátí'),
            value: _cfg.maxBrightness,
            onChanged: (v) => _set(_cfg.copyWith(maxBrightness: v))),
      SwitchRow(
          title: tr('Zrcadlit'),
          sub: tr('Pro čtení v odrazu, třeba ve skle'),
          value: _cfg.mirror,
          onChanged: (v) => _set(_cfg.copyWith(mirror: v))),
    ];
  }
}

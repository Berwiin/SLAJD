import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'desktop.dart';
import 'fonts.dart';
import 'prompter_editor.dart';
import 'prompter_models.dart';
import 'prompter_player.dart';
import 'prompter_view.dart';
import 'ui.dart';
import 'i18n.dart';

/// Zalozka PROMPTER: texty a nastaveni cteni.
class PrompterHome extends StatefulWidget {
  const PrompterHome({super.key});

  @override
  State<PrompterHome> createState() => _PrompterHomeState();
}

class _PrompterHomeState extends State<PrompterHome> with DesktopKeys {
  @override
  Map<LogicalKeyboardKey, VoidCallback> get desktopKeys => {
        LogicalKeyboardKey.enter: _play,
        LogicalKeyboardKey.numpadEnter: _play,
        LogicalKeyboardKey.keyN: () => _newScript(),
      };

  List<Script> _scripts = [];
  String? _selectedId;
  PrompterSettings _s = const PrompterSettings();
  bool _loaded = false;
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final scripts = await PrompterStore.loadScripts();
    final settings = await PrompterStore.loadSettings();
    final sel = await PrompterStore.loadSelected();
    if (!mounted) return;
    setState(() {
      _scripts = scripts;
      _s = settings;
      _selectedId = scripts.any((x) => x.id == sel) ? sel : (scripts.isNotEmpty ? scripts.first.id : null);
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  /// Na pocitaci se cte vzdy na cely monitor na sirku.
  bool get _landscape => isDesktop || _s.landscape;

  Script? get _selected {
    for (final s in _scripts) {
      if (s.id == _selectedId) return s;
    }
    return null;
  }

  void _setS(PrompterSettings s) {
    setState(() => _s = s);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () => PrompterStore.saveSettings(_s));
  }

  void _select(Script s) {
    HapticFeedback.selectionClick();
    setState(() => _selectedId = s.id);
    PrompterStore.saveSelected(s.id);
  }

  void _replace(Script s) {
    final i = _scripts.indexWhere((x) => x.id == s.id);
    setState(() {
      if (i >= 0) {
        _scripts[i] = s;
      } else {
        _scripts.insert(0, s);
      }
    });
    PrompterStore.saveScripts(_scripts);
  }

  Future<void> _newScript({String body = '', bool openEditor = true}) async {
    final s = Script.create(body: body);
    setState(() {
      _scripts.insert(0, s);
      _selectedId = s.id;
    });
    await PrompterStore.saveScripts(_scripts);
    await PrompterStore.saveSelected(s.id);
    if (openEditor && !isDesktop) await _edit(s);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Ve schránce není žádný text')), duration: Duration(seconds: 2)),
      );
      return;
    }
    await _newScript(body: text, openEditor: false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Vložen nový text ({n})', {'n': wordsLabel(countSpokenWords(text))})),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _edit(Script s) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ScriptEditorPage(script: s, wpm: _s.wpm, onChanged: _replace),
      ),
    );
    if (!mounted) return;
    // Prazdny novy text nema smysl drzet v seznamu.
    final i = _scripts.indexWhere((x) => x.id == s.id);
    if (i >= 0 && _scripts[i].body.trim().isEmpty && _scripts[i].title.trim().isEmpty) {
      setState(() {
        _scripts.removeAt(i);
        if (_selectedId == s.id) _selectedId = _scripts.isNotEmpty ? _scripts.first.id : null;
      });
      PrompterStore.saveScripts(_scripts);
      return;
    }
    if (result == 'play') {
      setState(() => _selectedId = s.id);
      PrompterStore.saveSelected(s.id);
      _play();
    }
  }

  void _duplicate(Script s) {
    final copy = Script.create(title: s.title.isEmpty ? '' : tr('{t} (kopie)', {'t': s.title}), body: s.body);
    final i = _scripts.indexWhere((x) => x.id == s.id);
    setState(() => _scripts.insert(i < 0 ? 0 : i + 1, copy));
    PrompterStore.saveScripts(_scripts);
  }

  void _delete(Script s) {
    final i = _scripts.indexWhere((x) => x.id == s.id);
    if (i < 0) return;
    setState(() {
      _scripts.removeAt(i);
      if (_selectedId == s.id) _selectedId = _scripts.isNotEmpty ? _scripts.first.id : null;
    });
    PrompterStore.saveScripts(_scripts);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Smazáno: {t}', {'t': s.displayTitle})),
        action: SnackBarAction(
          label: tr('VRÁTIT'),
          onPressed: () {
            if (!mounted) return;
            setState(() => _scripts.insert(i.clamp(0, _scripts.length), s));
            PrompterStore.saveScripts(_scripts);
          },
        ),
      ),
    );
  }

  Future<void> _play() async {
    final s = _selected;
    if (s == null) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    final result = await Navigator.of(context).push<PrompterSettings>(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => PrompterPlayerPage(script: s, settings: _s),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (result != null && mounted) _setS(result);
  }

  Widget _desktop() {
    final sel = _selected;
    return DesktopWorkspace(
      listTitle: tr('Texty'),
      listActions: [
        MiniButton(icon: Icons.content_paste_rounded, tooltip: tr('Vložit ze schránky'), onPressed: _paste),
        MiniButton(
            icon: Icons.add_rounded,
            tooltip: '${tr('Nový text')}  ${shortcutLabel('N')}',
            onPressed: () => _newScript()),
      ],
      list: _scripts.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Hint(tr('Zatím žádný text. Přidej nový tlačítkem + nebo vlož text ze schránky.')),
            )
          : ListView.builder(
              itemCount: _scripts.length,
              itemBuilder: (_, i) {
                final s = _scripts[i];
                return DesktopListRow(
                  key: ValueKey(s.id),
                  title: s.displayTitle,
                  subtitle: '${wordsLabel(s.words)} · ${formatDuration(s.words / _s.wpm * 60)}',
                  selected: s.id == _selectedId,
                  onTap: () => _select(s),
                  menu: {
                    tr('Číst'): () {
                      _select(s);
                      _play();
                    },
                    tr('Duplikovat'): () => _duplicate(s),
                    tr('Smazat'): () => _delete(s),
                  },
                );
              },
            ),
      title: sel?.displayTitle ?? 'Prompter',
      tools: [
        ToolButton(
            icon: Icons.play_arrow_rounded,
            label: tr('Číst'),
            shortcut: '${tr('Celá obrazovka')}  ${shortcutLabel('Enter')}',
            primary: true,
            onPressed: sel == null ? null : _play),
      ],
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
              child: Center(child: _preview()),
            ),
          ),
          Expanded(
            flex: 5,
            child: sel == null
                ? Center(
                    child: Text(tr('Vyber nebo přidej text vlevo.'), style: const TextStyle(color: Colors.white38)))
                : Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                    child: ScriptEditorPage(
                        key: ValueKey(sel.id), script: sel, wpm: _s.wpm, onChanged: _replace, embedded: true),
                  ),
          ),
        ],
      ),
      inspector: [
        Section(title: tr('PÍSMO'), children: _textControls()),
        Section(title: tr('ČTENÍ'), children: _readingControls()),
        Section(title: tr('SKLO A ZRCADLENÍ'), children: _mirrorControls()),
        Section(title: tr('KLÁVESY PŘI ČTENÍ'), children: [
          for (final k in [
            (tr('Mezerník'), tr('pauza a pokračování')),
            ('↑  ↓', tr('posun textu')),
            ('←  →', tr('rychlost')),
            ('R', tr('znovu od začátku')),
            ('M', tr('zrcadlení')),
            ('Esc', tr('konec')),
          ])
            FieldLabel(k.$2, value: k.$1),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox();
    if (isDesktop) return _desktop();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _preview(),
              Section(
                title: tr('TEXTY'),
                trailing: Text('${_scripts.length}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                children: _scriptList(),
              ),
              Section(title: tr('PÍSMO'), children: _textControls()),
              Section(title: tr('ČTENÍ'), children: _readingControls()),
              Section(title: tr('SKLO A ZRCADLENÍ'), children: _mirrorControls()),
              if (!isDesktop) Section(title: tr('OBRAZOVKA'), children: _screenControls()),
              Section(title: tr('OVLÁDÁNÍ'), children: [
                Hint(tr('Klepnutí: pauza a pokračování.\n'
                    'Tažení prstem: ruční posun textu.\n'
                    'Dva prsty: velikost písma.\n'
                    'Bluetooth ovladač nebo klávesnice: mezerník pauza, šipky nahoru a dolů posun, '
                    'šipky vlevo a vpravo rychlost, R znovu od začátku, Esc konec.')),
              ]),
            ],
          ),
        ),
        BottomBar(children: [
          SquareButton(icon: Icons.add_rounded, onPressed: () => _newScript(), tooltip: tr('Nový text')),
          const SizedBox(width: 10),
          SquareButton(icon: Icons.content_paste_rounded, onPressed: _paste, tooltip: tr('Vložit ze schránky')),
          const SizedBox(width: 10),
          Expanded(child: PlayButton(onPressed: _selected == null ? null : _play, label: tr('ČÍST'))),
        ]),
      ],
    );
  }

  // ------------------------------------------------------------------ nahled

  Widget _preview() {
    final mq = playScreenSize(context);
    final long = mq.longestSide, short = mq.shortestSide;
    final screen = _landscape ? Size(long, short) : Size(short, long);
    final text = _selected?.body ?? tr('Přidej text tlačítkem + nebo ho vlož ze schránky.');
    final preview = ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: AspectRatio(
        aspectRatio: screen.width / screen.height,
        child: PrompterPreview(text: text, settings: _s, screen: screen),
      ),
    );
    return GestureDetector(
      onTap: _selected == null ? null : _play,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1C21),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2E323A)),
        ),
        child: _landscape ? preview : Center(child: SizedBox(height: 300, child: preview)),
      ),
    );
  }

  // ------------------------------------------------------------------ texty

  List<Widget> _scriptList() {
    if (_scripts.isEmpty) {
      return [Hint(tr('Zatím žádný text. Přidej nový tlačítkem + nebo vlož text ze schránky.'))];
    }
    return [
      for (final s in _scripts) _scriptTile(s),
    ];
  }

  Widget _scriptTile(Script s) {
    final sel = s.id == _selectedId;
    final words = s.words;
    final dur = words / _s.wpm * 60;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: sel ? kAmber.withValues(alpha: 0.1) : kCard2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _select(s),
          onLongPress: () => _edit(s),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? kAmber : kLine),
            ),
            child: Row(
              children: [
                Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 18, color: sel ? kAmber : Colors.white30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('${wordsLabel(words)} · ${formatDuration(dur)}',
                          style: const TextStyle(fontSize: 11, color: Colors.white38)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr('Upravit'),
                  onPressed: () => _edit(s),
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.white60),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20, color: Colors.white38),
                  color: kCard2,
                  onSelected: (v) {
                    if (v == 'dup') _duplicate(s);
                    if (v == 'del') _delete(s);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'dup', child: Text(tr('Duplikovat'))),
                    PopupMenuItem(value: 'del', child: Text(tr('Smazat'))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ pismo

  List<Widget> _textControls() {
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final id in kPrompterFonts)
            FontTile(
              name: prompterFontName(id),
              hint: id == 'system' ? tr('Nejčitelnější') : tr(fontById(id).hint),
              style: TextStyle(
                fontFamily: id == 'system' ? kSystemFont : fontById(id).family,
                fontVariations: id == 'system' ? null : fontById(id).variations,
                fontSize: id == 'vt323' ? 20 : 15,
                fontWeight: FontWeight.w700,
              ),
              selected: _s.font == id,
              onTap: () => _setS(_s.copyWith(font: id)),
            ),
        ],
      ),
      const SizedBox(height: 12),
      FieldLabel(tr('Velikost písma'), value: _s.fontSize.round().toString()),
      Slider(
        min: 20,
        max: 140,
        value: _s.fontSize.clamp(20, 140).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(fontSize: v)),
      ),
      FieldLabel(tr('Řádkování'), value: _s.lineHeight.toStringAsFixed(2)),
      Slider(
        min: 1.0,
        max: 2.0,
        value: _s.lineHeight.clamp(1.0, 2.0).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(lineHeight: v)),
      ),
      FieldLabel(tr('Okraje'), value: '${(_s.margin * 100).round()} %'),
      Slider(
        min: 0,
        max: 0.25,
        value: _s.margin.clamp(0, 0.25).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(margin: v)),
      ),
      FieldLabel(tr('Zarovnání')),
      Pills<bool>(
        values: const [false, true],
        selected: _s.center,
        label: (c) => c ? tr('Na střed') : tr('Vlevo'),
        onChanged: (c) => _setS(_s.copyWith(center: c)),
      ),
      const SizedBox(height: 8),
      SwitchRow(title: tr('Tučné'), value: _s.bold, onChanged: (v) => _setS(_s.copyWith(bold: v))),
      SwitchRow(title: tr('Velká písmena'), value: _s.upper, onChanged: (v) => _setS(_s.copyWith(upper: v))),
      const SizedBox(height: 8),
      FieldLabel(tr('Barvy'), value: tr(_s.colors.name)),
      if (isDesktop)
        Wrap(runSpacing: 8, children: [for (final c in kSchemes) SizedBox(height: 44, child: _schemeTile(c))])
      else
        SizedBox(
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [for (final c in kSchemes) _schemeTile(c)],
          ),
        ),
    ];
  }

  Widget _schemeTile(PrompterScheme c) {
    final sel = _s.scheme == c.id;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        _setS(_s.copyWith(scheme: c.id));
      },
      child: Container(
        width: 62,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? kAmber : kLine, width: sel ? 2 : 1),
        ),
        alignment: Alignment.center,
        child: Text('Aa', style: TextStyle(color: c.fg, fontSize: 20, fontWeight: FontWeight.w800)),
      ),
    );
  }

  // ------------------------------------------------------------------ cteni

  List<Widget> _readingControls() {
    final sel = _selected;
    final dur = sel == null ? 0.0 : sel.words / _s.wpm * 60;
    return [
      FieldLabel(tr('Rychlost'), value: tr('{n} slov/min', {'n': _s.wpm.round()})),
      Slider(
        min: 60,
        max: 260,
        divisions: 40,
        value: _s.wpm.clamp(60, 260).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(wpm: v)),
      ),
      Hint(sel == null
          ? tr('Běžná řeč je kolem 130 až 160 slov za minutu.')
          : tr('Vybraný text potrvá asi {d}. Běžná řeč je kolem 130 až 160 slov za minutu.',
              {'d': formatDuration(dur)})),
      FieldLabel(tr('Odpočet před startem')),
      Pills<int>(
        values: const [0, 3, 5, 10],
        selected: _s.countdown,
        label: (c) => c == 0 ? tr('Bez') : '$c s',
        onChanged: (c) => _setS(_s.copyWith(countdown: c)),
      ),
      const SizedBox(height: 8),
      SwitchRow(
          title: tr('Čtecí linie a šipka'),
          sub: tr('Ukazuje řádek, který právě čteš'),
          value: _s.marker,
          onChanged: (v) => _setS(_s.copyWith(marker: v))),
      FieldLabel(tr('Poloha čtecí linie'), value: tr('{n} % shora', {'n': (_s.markerPos * 100).round()})),
      Slider(
        min: 0.1,
        max: 0.7,
        value: _s.markerPos.clamp(0.1, 0.7).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(markerPos: v)),
      ),
      Hint(tr('Čím blíž k horní hraně, tím blíž je pohled ke kameře.')),
      SwitchRow(
          title: tr('Ztmavit okolí'),
          sub: tr('Řádky mimo čtecí linii jsou tlumené'),
          value: _s.fade,
          onChanged: (v) => _setS(_s.copyWith(fade: v))),
      SwitchRow(
          title: tr('Zastavit na [PAUZA]'),
          sub: tr('Text se sám zastaví na značce'),
          value: _s.autoPause,
          onChanged: (v) => _setS(_s.copyWith(autoPause: v))),
      SwitchRow(
          title: tr('Čas a průběh'),
          sub: tr('Uplynulý a zbývající čas dole'),
          value: _s.showTime,
          onChanged: (v) => _setS(_s.copyWith(showTime: v))),
      SwitchRow(title: tr('Opakovat dokola'), value: _s.loop, onChanged: (v) => _setS(_s.copyWith(loop: v))),
    ];
  }

  // ------------------------------------------------------------------ sklo

  List<Widget> _mirrorControls() {
    return [
      isDesktop
          ? Hint(tr(
              'Monitor nebo notebook leží pod šikmým sklem teleprompteru. Sklo obraz zrcadlí, proto se text zobrazí obráceně a v odrazu se čte správně.'))
          : Hint(tr('U profesionálního teleprompteru leží telefon displejem nahoru pod šikmým sklem. '
              'Sklo text odráží a zrcadlově ho otočí, proto se musí zobrazit obráceně, aby se v odrazu četl správně. '
              'Černé pozadí se ve skle neodráží, takže kamera vidí skrz a ty vidíš jen písmena.')),
      FieldLabel(tr('Zrcadlení')),
      Pills<int>(
        values: const [0, 1, 2, 3],
        selected: _s.mirror,
        label: (m) => tr(kMirrorNames[m]),
        onChanged: (m) => _setS(_s.copyWith(mirror: m)),
      ),
      Hint(tr('Běžné sklo potřebuje Vodorovně. Když je text v odrazu vzhůru nohama, zvol Svisle. '
          'Otočit jen obrátí obraz o 180 stupňů bez zrcadlení, hodí se pro čtení přímo z displeje.')),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _setS(_s.glassPreset());
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(tr('Nastaveno pro sklo: zrcadlení, černé pozadí, linie a maximální jas')),
                duration: Duration(seconds: 2),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: kAmber,
            side: const BorderSide(color: kAmber),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.flip_rounded),
          label: Text(tr('NASTAVIT PRO SKLO'), style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5)),
        ),
      ),
    ];
  }

  List<Widget> _screenControls() {
    return [
      FieldLabel(tr('Orientace')),
      Pills<bool>(
        values: const [true, false],
        selected: _s.landscape,
        label: (l) => l ? tr('Na šířku') : tr('Na výšku'),
        onChanged: (l) => _setS(_s.copyWith(landscape: l)),
      ),
      const SizedBox(height: 8),
      SwitchRow(
          title: tr('Maximální jas'),
          sub: tr('Ve skle je pak text lépe vidět'),
          value: _s.maxBrightness,
          onChanged: (v) => _setS(_s.copyWith(maxBrightness: v))),
    ];
  }
}

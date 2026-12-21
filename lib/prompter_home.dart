import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fonts.dart';
import 'prompter_editor.dart';
import 'prompter_models.dart';
import 'prompter_player.dart';
import 'prompter_view.dart';
import 'ui.dart';

/// Zalozka PROMPTER: texty a nastaveni cteni.
class PrompterHome extends StatefulWidget {
  const PrompterHome({super.key});

  @override
  State<PrompterHome> createState() => _PrompterHomeState();
}

class _PrompterHomeState extends State<PrompterHome> {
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
    if (openEditor) await _edit(s);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ve schránce není žádný text'), duration: Duration(seconds: 2)),
      );
      return;
    }
    await _newScript(body: text, openEditor: false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Vložen nový text (${countSpokenWords(text)} slov)'),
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
    final copy = Script.create(title: s.title.isEmpty ? '' : '${s.title} (kopie)', body: s.body);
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
        content: Text('Smazáno: ${s.displayTitle}'),
        action: SnackBarAction(
          label: 'VRÁTIT',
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

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _preview(),
              Section(
                title: 'TEXTY',
                trailing: Text('${_scripts.length}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                children: _scriptList(),
              ),
              Section(title: 'PÍSMO', children: _textControls()),
              Section(title: 'ČTENÍ', children: _readingControls()),
              Section(title: 'SKLO A ZRCADLENÍ', children: _mirrorControls()),
              Section(title: 'OBRAZOVKA', children: _screenControls()),
              Section(title: 'OVLÁDÁNÍ', children: const [
                Hint('Klepnutí: pauza a pokračování.\n'
                    'Tažení prstem: ruční posun textu.\n'
                    'Dva prsty: velikost písma.\n'
                    'Bluetooth ovladač nebo klávesnice: mezerník pauza, šipky nahoru a dolů posun, '
                    'šipky vlevo a vpravo rychlost, R znovu od začátku, Esc konec.'),
              ]),
            ],
          ),
        ),
        BottomBar(children: [
          SquareButton(icon: Icons.add_rounded, onPressed: () => _newScript(), tooltip: 'Nový text'),
          const SizedBox(width: 10),
          SquareButton(icon: Icons.content_paste_rounded, onPressed: _paste, tooltip: 'Vložit ze schránky'),
          const SizedBox(width: 10),
          Expanded(child: PlayButton(onPressed: _selected == null ? null : _play, label: 'ČÍST')),
        ]),
      ],
    );
  }

  // ------------------------------------------------------------------ nahled

  Widget _preview() {
    final mq = MediaQuery.of(context).size;
    final long = mq.longestSide, short = mq.shortestSide;
    final screen = _s.landscape ? Size(long, short) : Size(short, long);
    final text = _selected?.body ?? 'Přidej text tlačítkem + nebo ho vlož ze schránky.';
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
        child: _s.landscape ? preview : Center(child: SizedBox(height: 300, child: preview)),
      ),
    );
  }

  // ------------------------------------------------------------------ texty

  List<Widget> _scriptList() {
    if (_scripts.isEmpty) {
      return const [Hint('Zatím žádný text. Přidej nový tlačítkem + nebo vlož text ze schránky.')];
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
                      Text('$words slov · ${formatDuration(dur)}',
                          style: const TextStyle(fontSize: 11, color: Colors.white38)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Upravit',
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
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'dup', child: Text('Duplikovat')),
                    PopupMenuItem(value: 'del', child: Text('Smazat')),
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
              hint: id == 'system' ? 'Nejčitelnější' : fontById(id).hint,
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
      FieldLabel('Velikost písma', value: _s.fontSize.round().toString()),
      Slider(
        min: 20,
        max: 140,
        value: _s.fontSize.clamp(20, 140).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(fontSize: v)),
      ),
      FieldLabel('Řádkování', value: _s.lineHeight.toStringAsFixed(2)),
      Slider(
        min: 1.0,
        max: 2.0,
        value: _s.lineHeight.clamp(1.0, 2.0).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(lineHeight: v)),
      ),
      FieldLabel('Okraje', value: '${(_s.margin * 100).round()} %'),
      Slider(
        min: 0,
        max: 0.25,
        value: _s.margin.clamp(0, 0.25).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(margin: v)),
      ),
      const FieldLabel('Zarovnání'),
      Pills<bool>(
        values: const [false, true],
        selected: _s.center,
        label: (c) => c ? 'Na střed' : 'Vlevo',
        onChanged: (c) => _setS(_s.copyWith(center: c)),
      ),
      const SizedBox(height: 8),
      SwitchRow(title: 'Tučné', value: _s.bold, onChanged: (v) => _setS(_s.copyWith(bold: v))),
      SwitchRow(title: 'Velká písmena', value: _s.upper, onChanged: (v) => _setS(_s.copyWith(upper: v))),
      const SizedBox(height: 8),
      FieldLabel('Barvy', value: _s.colors.name),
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
      FieldLabel('Rychlost', value: '${_s.wpm.round()} slov/min'),
      Slider(
        min: 60,
        max: 260,
        divisions: 40,
        value: _s.wpm.clamp(60, 260).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(wpm: v)),
      ),
      Hint(sel == null
          ? 'Běžná řeč je kolem 130 až 160 slov za minutu.'
          : 'Vybraný text potrvá asi ${formatDuration(dur)}. Běžná řeč je kolem 130 až 160 slov za minutu.'),
      const FieldLabel('Odpočet před startem'),
      Pills<int>(
        values: const [0, 3, 5, 10],
        selected: _s.countdown,
        label: (c) => c == 0 ? 'Bez' : '$c s',
        onChanged: (c) => _setS(_s.copyWith(countdown: c)),
      ),
      const SizedBox(height: 8),
      SwitchRow(
          title: 'Čtecí linie a šipka',
          sub: 'Ukazuje řádek, který právě čteš',
          value: _s.marker,
          onChanged: (v) => _setS(_s.copyWith(marker: v))),
      FieldLabel('Poloha čtecí linie', value: '${(_s.markerPos * 100).round()} % shora'),
      Slider(
        min: 0.1,
        max: 0.7,
        value: _s.markerPos.clamp(0.1, 0.7).toDouble(),
        onChanged: (v) => _setS(_s.copyWith(markerPos: v)),
      ),
      const Hint('Čím blíž k horní hraně, tím blíž je pohled ke kameře.'),
      SwitchRow(
          title: 'Ztmavit okolí',
          sub: 'Řádky mimo čtecí linii jsou tlumené',
          value: _s.fade,
          onChanged: (v) => _setS(_s.copyWith(fade: v))),
      SwitchRow(
          title: 'Zastavit na [PAUZA]',
          sub: 'Text se sám zastaví na značce',
          value: _s.autoPause,
          onChanged: (v) => _setS(_s.copyWith(autoPause: v))),
      SwitchRow(
          title: 'Čas a průběh',
          sub: 'Uplynulý a zbývající čas dole',
          value: _s.showTime,
          onChanged: (v) => _setS(_s.copyWith(showTime: v))),
      SwitchRow(title: 'Opakovat dokola', value: _s.loop, onChanged: (v) => _setS(_s.copyWith(loop: v))),
    ];
  }

  // ------------------------------------------------------------------ sklo

  List<Widget> _mirrorControls() {
    return [
      const Hint('U profesionálního teleprompteru leží telefon displejem nahoru pod šikmým sklem. '
          'Sklo text odráží a zrcadlově ho otočí, proto se musí zobrazit obráceně, aby se v odrazu četl správně. '
          'Černé pozadí se ve skle neodráží, takže kamera vidí skrz a ty vidíš jen písmena.'),
      const FieldLabel('Zrcadlení'),
      Pills<int>(
        values: const [0, 1, 2, 3],
        selected: _s.mirror,
        label: (m) => kMirrorNames[m],
        onChanged: (m) => _setS(_s.copyWith(mirror: m)),
      ),
      const Hint('Běžné sklo potřebuje Vodorovně. Když je text v odrazu vzhůru nohama, zvol Svisle. '
          'Otočit jen obrátí obraz o 180 stupňů bez zrcadlení, hodí se pro čtení přímo z displeje.'),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _setS(_s.glassPreset());
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Nastaveno pro sklo: zrcadlení, černé pozadí, linie a maximální jas'),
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
          label: const Text('NASTAVIT PRO SKLO', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5)),
        ),
      ),
    ];
  }

  List<Widget> _screenControls() {
    return [
      const FieldLabel('Orientace'),
      Pills<bool>(
        values: const [true, false],
        selected: _s.landscape,
        label: (l) => l ? 'Na šířku' : 'Na výšku',
        onChanged: (l) => _setS(_s.copyWith(landscape: l)),
      ),
      const SizedBox(height: 8),
      SwitchRow(
          title: 'Maximální jas',
          sub: 'Ve skle je pak text lépe vidět',
          value: _s.maxBrightness,
          onChanged: (v) => _setS(_s.copyWith(maxBrightness: v))),
    ];
  }
}

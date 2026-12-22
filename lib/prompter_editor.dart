import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'prompter_models.dart';
import 'ui.dart';
import 'i18n.dart';

/// Uprava jednoho textu. Uklada se prubezne, vysledek 'play' znamena hned cist.
class ScriptEditorPage extends StatefulWidget {
  final Script script;
  final double wpm;
  final ValueChanged<Script> onChanged;

  /// Soucast okna na pocitaci: bez hlavicky, zmeny se hlasi hned.
  final bool embedded;
  const ScriptEditorPage(
      {super.key, required this.script, required this.wpm, required this.onChanged, this.embedded = false});

  @override
  State<ScriptEditorPage> createState() => _ScriptEditorPageState();
}

class _ScriptEditorPageState extends State<ScriptEditorPage> {
  late Script _script = widget.script;
  late final TextEditingController _title = TextEditingController(text: widget.script.title);
  late final TextEditingController _body = TextEditingController(text: widget.script.body);
  final FocusNode _bodyFocus = FocusNode();
  Timer? _saveTimer;
  int _words = 0;

  @override
  void initState() {
    super.initState();
    _words = countSpokenWords(_body.text);
  }

  void _changed() {
    _script = _script.copyWith(title: _title.text, body: _body.text);
    setState(() => _words = countSpokenWords(_body.text));
    _saveTimer?.cancel();
    if (widget.embedded) {
      widget.onChanged(_script);
    } else {
      _saveTimer = Timer(const Duration(milliseconds: 500), _flush);
    }
  }

  void _flush() {
    _saveTimer?.cancel();
    widget.onChanged(_script);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _title.dispose();
    _body.dispose();
    _bodyFocus.dispose();
    super.dispose();
  }

  void _insert(String s, {int cursorBack = 0}) {
    insertAtCursor(_body, s);
    if (cursorBack > 0) {
      final o = _body.selection.baseOffset - cursorBack;
      _body.selection = TextSelection.collapsed(offset: o < 0 ? 0 : o);
    }
    _bodyFocus.requestFocus();
    _changed();
  }

  Future<void> _pasteAtCursor() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text ?? '';
    if (t.isEmpty) return;
    _insert(t);
  }

  void _upperSelection() {
    final sel = _body.selection;
    if (!sel.isValid || sel.isCollapsed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Nejdřív označ část textu')), duration: Duration(seconds: 2)),
      );
      return;
    }
    final text = _body.text;
    final part = text.substring(sel.start, sel.end);
    final up = part.toUpperCase() == part ? part.toLowerCase() : part.toUpperCase();
    _body.value = TextEditingValue(
      text: text.replaceRange(sel.start, sel.end, up),
      selection: TextSelection(baseOffset: sel.start, extentOffset: sel.start + up.length),
    );
    _changed();
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: Text(tr('Vymazat celý text?')),
        content: Text(tr('Text se smaže. Vrátit to půjde jen gestem zpět na klávesnici.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('ZRUŠIT'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('VYMAZAT'))),
        ],
      ),
    );
    if (ok == true) {
      _body.clear();
      _changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dur = _words / widget.wpm * 60;
    if (widget.embedded) return _content(dur);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _flush();
      },
      child: _scaffold(dur),
    );
  }

  Widget _scaffold(double dur) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: Colors.transparent,
        title: Text(tr('TEXT'), style: TextStyle(fontSize: 15, letterSpacing: 3, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: tr('Číst'),
            onPressed: () => Navigator.of(context).pop('play'),
            icon: const Icon(Icons.play_circle_fill_rounded, color: kAmber, size: 30),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ContentWidth(child: _content(dur)),
    );
  }

  List<Widget> _chips() => [
        InsertChip(label: tr('Vložit ze schránky'), accent: true, onTap: _pasteAtCursor),
        InsertChip(
            label: I18n.isEn ? '[PAUSE]' : '[PAUZA]', onTap: () => _insert(I18n.isEn ? '\n[PAUSE]\n' : '\n[PAUZA]\n')),
        InsertChip(label: tr('[poznámka]'), onTap: () => _insert('[]', cursorBack: 1)),
        InsertChip(label: tr('Aa velká/malá'), onTap: _upperSelection),
        InsertChip(label: tr('Vymazat vše'), onTap: _clearAll),
      ];

  Widget _content(double dur) {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              controller: _title,
              maxLength: 60,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
              decoration: fieldDecoration(tr('Název'), hint: tr('nepovinný')),
              onChanged: (_) => _changed(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(wordsLabel(_words), style: const TextStyle(fontSize: 12, color: kAmber)),
                const SizedBox(width: 10),
                Text(tr('asi {d} při {w} sl/min', {'d': formatDuration(dur), 'w': widget.wpm.round()}),
                    style: const TextStyle(fontSize: 12, color: Colors.white38)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Stack(fit: StackFit.expand, children: [
                TextField(
                  controller: _body,
                  focusNode: _bodyFocus,
                  autofocus: widget.embedded && widget.script.body.isEmpty,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontSize: 17, height: 1.45, color: Colors.white, fontFamily: null),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: kCard,
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  onChanged: (_) => _changed(),
                ),
                if (_body.text.isEmpty)
                  IgnorePointer(
                      child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                              tr('Sem napiš nebo vlož text, který budeš číst.\n\n'
                                  '[poznámky piš do hranatých závorek]\n'
                                  '[PAUZA] text zastaví'),
                              style: const TextStyle(fontSize: 17, height: 1.45, color: Colors.white24)))),
              ]),
            ),
          ),
          if (widget.embedded)
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                child: SizedBox(width: double.infinity, child: Wrap(runSpacing: 6, children: _chips())))
          else
            Container(
                height: 50,
                padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                child: ListView(scrollDirection: Axis.horizontal, children: _chips())),
        ],
      ),
    );
  }
}

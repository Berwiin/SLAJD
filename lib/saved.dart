import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fonts.dart';
import 'ui.dart';
import 'models.dart';
import 'panel.dart';
import 'store.dart';
import 'i18n.dart';

class SavedChoice {
  final SignConfig config;
  final bool play;
  const SavedChoice(this.config, this.play);
}

class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  List<SignConfig>? _items;

  @override
  void initState() {
    super.initState();
    Store.loadSaved().then((l) {
      if (mounted) setState(() => _items = l);
    });
  }

  void _remove(int i) {
    final l = [..._items!]..removeAt(i);
    setState(() => _items = l);
    Store.saveAll(l);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: Colors.transparent,
        title: Text(tr('ULOŽENÉ'), style: TextStyle(fontSize: 15, letterSpacing: 3, fontWeight: FontWeight.w800)),
      ),
      body: ContentWidth(
          child: items == null
              ? const SizedBox()
              : items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          tr('Zatím nic. Ulož si text tlačítkem se záložkou vedle SPUSTIT.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white38, height: 1.5),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _tile(items[i], i),
                    )),
    );
  }

  Widget _tile(SignConfig c, int i) {
    final title = [if (c.prefix.isNotEmpty) c.prefix, c.text].join('  ');
    return Dismissible(
      key: ValueKey('$i${c.hashCode}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: const Color(0xFF5A1414), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => _remove(i),
      child: Material(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(SavedChoice(c, false)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(width: 120, height: 52, child: SignPanel(config: c)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? tr('(prázdné)') : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${fontById(c.font).name} · ${tr(kStyleNames[c.style]!)} · ${tr(colorById(c.color).name)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: Colors.white38),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.of(context).pop(SavedChoice(c, true));
                  },
                  icon: const Icon(Icons.play_circle_fill_rounded, color: kAmber, size: 34),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

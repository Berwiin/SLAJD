import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'ui.dart';

/// Rozlozeni pro Mac a Windows: lista s rezimy, seznam, pracovni plocha, nastaveni.

const Color kSide = Color(0xFF0C0E11);

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// Popis zkratky, napr. "⌘S" na Macu a "Ctrl+S" na Windows.
String shortcutLabel(String key) => _mac ? '⌘$key' : 'Ctrl+$key';

/// Klavesove zkratky s Cmd (Mac) nebo Ctrl (Windows). Plati jen pro prave
/// zobrazenou zalozku a jen kdyz pres ni neni otevrene prehravani nebo dialog.
mixin DesktopKeys<T extends StatefulWidget> on State<T> {
  Map<LogicalKeyboardKey, VoidCallback> get desktopKeys;

  bool _onHardwareKey(KeyEvent e) {
    if (!mounted || e is! KeyDownEvent) return false;
    final k = HardwareKeyboard.instance;
    if (!(_mac ? k.isMetaPressed : k.isControlPressed) || k.isAltPressed) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    // Cisla podle polohy klavesy: na ceske klavesnici jsou na nich pismena s hacky.
    final key = switch (e.physicalKey) {
      PhysicalKeyboardKey.digit1 || PhysicalKeyboardKey.numpad1 => LogicalKeyboardKey.digit1,
      PhysicalKeyboardKey.digit2 || PhysicalKeyboardKey.numpad2 => LogicalKeyboardKey.digit2,
      _ => e.logicalKey,
    };
    final f = desktopKeys[key];
    if (f == null) return false;
    f();
    return true;
  }

  @override
  void initState() {
    super.initState();
    if (isDesktop) HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    super.dispose();
  }
}

/// Svisla lista uplne vlevo.
class DesktopRail extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onSelect;
  final ValueChanged<AppLang> onLanguage;
  const DesktopRail({super.key, required this.tab, required this.onSelect, required this.onLanguage});

  @override
  Widget build(BuildContext context) {
    Widget item(int i, IconData icon, String label) {
      final sel = tab == i;
      return Tooltip(
        message: '$label  ${shortcutLabel('${i + 1}')}',
        waitDuration: const Duration(milliseconds: 600),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Material(
            color: sel ? kAmber.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelect(i),
              child: SizedBox(
                width: double.infinity,
                height: 58,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 22, color: sel ? kAmber : Colors.white54),
                    const SizedBox(height: 5),
                    Text(label,
                        style: TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w600, color: sel ? kAmber : Colors.white54)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 84,
      decoration: const BoxDecoration(color: kSide, border: Border(right: BorderSide(color: kLine))),
      child: Column(
        children: [
          const SizedBox(height: 14),
          const Text('SLAJD',
              style: TextStyle(
                fontFamily: 'Jersey15',
                fontSize: 27,
                color: kAmber,
                letterSpacing: 1,
                shadows: [Shadow(color: Color(0x88FFA21F), blurRadius: 10)],
              )),
          const SizedBox(height: 18),
          item(0, Icons.grid_on_rounded, 'Panel'),
          item(1, Icons.subject_rounded, 'Prompter'),
          const Spacer(),
          PopupMenuButton<AppLang>(
            tooltip: tr('Jazyk'),
            color: kCard2,
            icon: const Icon(Icons.language_rounded, size: 20, color: Colors.white54),
            initialValue: I18n.setting.value,
            onSelected: onLanguage,
            itemBuilder: (_) => [
              PopupMenuItem(value: AppLang.auto, height: 38, child: Text(tr('Automaticky'))),
              const PopupMenuItem(value: AppLang.cs, height: 38, child: Text('Čeština')),
              const PopupMenuItem(value: AppLang.en, height: 38, child: Text('English')),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

/// Seznam | plocha s listou nastroju | nastaveni.
class DesktopWorkspace extends StatelessWidget {
  final String listTitle;
  final List<Widget> listActions;
  final Widget list;
  final String title;
  final List<Widget> tools;
  final Widget body;
  final List<Widget> inspector;
  const DesktopWorkspace({
    super.key,
    required this.listTitle,
    this.listActions = const [],
    required this.list,
    required this.title,
    required this.tools,
    required this.body,
    required this.inspector,
  });

  static const double _bar = 56;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > 1080;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: wide ? 250 : 200,
            decoration: const BoxDecoration(color: kSide, border: Border(right: BorderSide(color: kLine))),
            child: Column(
              children: [
                SizedBox(
                  height: _bar,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                    child: Row(children: [
                      Expanded(
                        child: Text(listTitle,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white70)),
                      ),
                      ...listActions,
                    ]),
                  ),
                ),
                Expanded(child: list),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: _bar,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
                  child: Row(children: [
                    Expanded(
                      child: Text(title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
                    ...tools,
                  ]),
                ),
                Expanded(child: body),
              ],
            ),
          ),
          Container(
            width: wide ? 340 : 304,
            decoration: const BoxDecoration(color: kSide, border: Border(left: BorderSide(color: kLine))),
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: inspector),
          ),
        ],
      );
    });
  }
}

/// Radek v seznamu vlevo. Pravy klik otevre stejnou nabidku jako tri tecky.
class DesktopListRow extends StatefulWidget {
  final String title;
  final String subtitle;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onOpen;
  final Map<String, VoidCallback> menu;
  const DesktopListRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    required this.selected,
    required this.onTap,
    this.onOpen,
    this.menu = const {},
  });

  @override
  State<DesktopListRow> createState() => _DesktopListRowState();
}

class _DesktopListRowState extends State<DesktopListRow> {
  bool _hover = false;

  Future<void> _menuAt(Offset p) async {
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final v = await showMenu<String>(
      context: context,
      color: kCard2,
      position: RelativeRect.fromRect(p & Size.zero, Offset.zero & overlay.size),
      items: [
        for (final k in widget.menu.keys) PopupMenuItem(value: k, height: 36, child: Text(k)),
      ],
    );
    if (v != null) widget.menu[v]!();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
        child: Material(
          color: w.selected ? kAmber.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: w.onTap,
            onSecondaryTapUp: w.menu.isEmpty ? null : (d) => _menuAt(d.globalPosition),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 0, 7),
              child: Row(
                children: [
                  if (w.leading != null) ...[w.leading!, const SizedBox(width: 10)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(w.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: w.selected ? kAmber : Colors.white)),
                        const SizedBox(height: 2),
                        Text(w.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10.5, color: Colors.white38)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: _hover && w.menu.isNotEmpty
                        ? Builder(
                            builder: (b) => IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.more_horiz, size: 17, color: Colors.white60),
                              onPressed: () {
                                final r = b.findRenderObject()! as RenderBox;
                                _menuAt(r.localToGlobal(Offset(0, r.size.height)));
                              },
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tlacitko v liste nastroju. [primary] je hlavni akce.
class ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? shortcut;
  final bool primary;
  final VoidCallback? onPressed;
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    this.shortcut,
    this.primary = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    const pad = EdgeInsets.symmetric(horizontal: 14);
    const size = Size(0, 36);
    final text = Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700));
    final child = primary
        ? FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: kAmber,
              foregroundColor: Colors.black,
              disabledBackgroundColor: kLine,
              shape: shape,
              padding: pad,
              minimumSize: size,
            ),
            icon: Icon(icon, size: 19),
            label: text,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: const BorderSide(color: kLine),
              shape: shape,
              padding: pad,
              minimumSize: size,
            ),
            icon: Icon(icon, size: 17),
            label: text,
          );
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: shortcut == null
          ? child
          : Tooltip(message: shortcut!, waitDuration: const Duration(milliseconds: 500), child: child),
    );
  }
}

/// Mala ikona v hlavicce seznamu.
class MiniButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const MiniButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 32,
        height: 32,
        child: IconButton(
          padding: EdgeInsets.zero,
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 19, color: Colors.white60),
        ),
      );
}

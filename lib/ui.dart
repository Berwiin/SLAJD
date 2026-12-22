import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'i18n.dart';

/// Mac a Windows: okno misto telefonu, cela obrazovka se zapina az pri prehravani.
bool get isDesktop => defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows;

/// Velikost obrazovky, na ktere se bude prehravat (na pocitaci cely monitor, ne okno).
Size playScreenSize(BuildContext context) {
  if (isDesktop) {
    final d = View.of(context).display;
    final s = d.size / d.devicePixelRatio;
    if (s.width > 0 && s.height > 0 && s.isFinite) return s;
  }
  return MediaQuery.of(context).size;
}

/// V sirokem okne drzi obsah uprostred v rozumne sirce.
class ContentWidth extends StatelessWidget {
  final Widget child;
  const ContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: child),
      );
}

const Color kAmber = Color(0xFFFFA21F);
const Color kBg = Color(0xFF07080A);
const Color kCard = Color(0xFF111317);
const Color kCard2 = Color(0xFF181B20);
const Color kLine = Color(0xFF23262D);
const String kUiFont = 'JetBrainsMono';

/// Nadpis sekce a karta s ovladacimi prvky.
class Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? trailing;
  const Section({super.key, required this.title, required this.children, this.trailing});

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 11, letterSpacing: 1.5, color: Colors.white60, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, color: kAmber),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 12, letterSpacing: 2.5, color: Colors.white60, fontWeight: FontWeight.w700)),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  final String? value;
  const FieldLabel(this.text, {super.key, this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Row(
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Colors.white70))),
          if (value != null) Text(value!, style: const TextStyle(fontSize: 13, color: kAmber)),
        ],
      ),
    );
  }
}

class Hint extends StatelessWidget {
  final String text;
  const Hint(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 11, color: Colors.white38, height: 1.45)),
      );
}

/// Rada tlacitek, z nichz je vybrane prave jedno.
class Pills<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  const Pills({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: kCard2, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                  decoration: BoxDecoration(
                    color: v == selected ? kAmber : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label(v),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: v == selected ? Colors.black : Colors.white70,
                        ),
                      )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SwitchRow extends StatelessWidget {
  final String title;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchRow({super.key, required this.title, this.sub, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, color: Colors.white70)),
                if (sub != null) Text(sub!, style: const TextStyle(fontSize: 10.5, color: Colors.white30)),
              ],
            ),
          ),
          if (isDesktop)
            SizedBox(width: 40, height: 30, child: FittedBox(child: Switch(value: value, onChanged: onChanged)))
          else
            Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Velke tlacitko s obrysem (napr. Ulozit, Seznam).
class SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  const SquareButton({super.key, required this.icon, this.onPressed, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final b = SizedBox(
      height: 54,
      width: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: kLine),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Icon(icon, color: Colors.white70),
      ),
    );
    return tooltip == null ? b : Tooltip(message: tooltip!, child: b);
  }
}

class PlayButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String? label;
  const PlayButton({super.key, required this.onPressed, this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: kAmber,
          foregroundColor: Colors.black,
          disabledBackgroundColor: kLine,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: const Icon(Icons.play_arrow_rounded, size: 28),
        label: Text(label ?? tr('SPUSTIT'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 3)),
      ),
    );
  }
}

/// Spodni lista s akcemi nad domovskym indikatorem.
class BottomBar extends StatelessWidget {
  final List<Widget> children;
  const BottomBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + inset),
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(top: BorderSide(color: kLine)),
      ),
      child: Row(children: children),
    );
  }
}

/// Vyber pisma: nazev napsany svym vlastnim pismem.
class FontTile extends StatelessWidget {
  final String name;
  final String hint;
  final TextStyle style;
  final bool selected;
  final VoidCallback onTap;
  const FontTile({
    super.key,
    required this.name,
    required this.hint,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? kAmber.withValues(alpha: 0.14) : kCard2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? kAmber : kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: style.copyWith(color: selected ? kAmber : Colors.white)),
            const SizedBox(height: 2),
            Text(hint, style: const TextStyle(fontSize: 9.5, color: Colors.white38)),
          ],
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration(String label, {Widget? suffix, String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      floatingLabelStyle: const TextStyle(color: kAmber),
      filled: true,
      fillColor: kCard,
      counterText: '',
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kAmber, width: 1.2),
      ),
    );

/// Male tlacitko, ktere vlozi text (symbol, znacku).
class InsertChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool accent;
  const InsertChip({super.key, required this.label, required this.onTap, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: accent ? kAmber.withValues(alpha: 0.12) : kCard2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent ? kAmber.withValues(alpha: 0.5) : kLine),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 13, color: accent ? kAmber : Colors.white70, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

/// Vlozi text na misto kurzoru v poli.
void insertAtCursor(TextEditingController c, String insert) {
  final text = c.text;
  final sel = c.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;
  final next = text.replaceRange(start, end, insert);
  c.value = TextEditingValue(
    text: next,
    selection: TextSelection.collapsed(offset: start + insert.length),
  );
}

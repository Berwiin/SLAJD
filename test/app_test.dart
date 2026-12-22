import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slajd/i18n.dart';
import 'package:slajd/main.dart';
import 'package:slajd/models.dart';
import 'package:slajd/panel.dart';
import 'package:slajd/player.dart';
import 'package:slajd/prompter_editor.dart';
import 'package:slajd/prompter_models.dart';
import 'package:slajd/prompter_player.dart';
import 'package:slajd/raster.dart';
import 'package:slajd/fonts.dart';
import 'package:slajd/saved.dart';
import 'package:slajd/store.dart';

/// Obrazky se ukladaji jen kdyz je nastavene SHOTS=1.
final bool shots = Platform.environment['SHOTS'] == '1';

Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final f in manifest) {
    final family = f['family'] as String;
    final names = [
      family,
      if (family == 'Rajdhani') ...['CupertinoSystemDisplay', 'Roboto', 'Segoe UI']
    ];
    for (final n in names) {
      final loader = FontLoader(n);
      for (final a in f['fonts'] as List<dynamic>) {
        loader.addFont(rootBundle.load(a['asset'] as String));
      }
      await loader.load();
    }
  }
}

/// Prevod pisma na body bezi mimo testovaci hodiny, proto se stridaji.
Future<void> settle(WidgetTester t, [int n = 40]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 8)));
    await t.pump(const Duration(milliseconds: 40));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  if (shots) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
}

void size(WidgetTester t, double w, double h) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(w, h);
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(loadFonts);

  test('znacky casu a data', () {
    final d = DateTime(2026, 12, 22, 9, 5, 7);
    I18n.setting.value = AppLang.cs;
    expect(expandTokens('{čas} {čas:s} {den} {datum}', d), '9:05 9:05:07 úterý 22. 12. 2026');
    I18n.setting.value = AppLang.en;
    expect(expandTokens('{time} {time:s} {day} {date}', d), '9:05 9:05:07 Tuesday 22 Dec 2026');
  });

  testWidgets('kazde pismo se prevede na body a vejde se', (t) async {
    await t.runAsync(() async {
      for (final f in kFonts) {
        final r =
            await rasterizeSign(messages: const ['Příliš ŽLUŤOUČKÝ'], prefix: '22', font: f, rows: 24, spacing: 0);
        expect(r.messages.single.width, greaterThan(20), reason: f.id);
        expect(r.messages.single.data.any((v) => v == 1), isTrue, reason: f.id);
      }
    });
  });

  for (final lang in [AppLang.cs, AppLang.en]) {
    final l = lang.name;
    for (final w in [375.0, 430.0]) {
      testWidgets('obrazovky $l ${w.round()}', (t) async {
        SharedPreferences.setMockInitialValues({'lang': l});
        await I18n.load();
        size(t, w, w == 375 ? 667 : 932);
        await t.pumpWidget(const SlajdApp());
        await settle(t);
        await shot(t, '${l}_${w.round()}_panel');
        for (var i = 0; i < 3; i++) {
          await t.drag(find.byType(ListView).first, const Offset(0, -620), warnIfMissed: false);
          await settle(t, 6);
          await shot(t, '${l}_${w.round()}_panel_$i');
        }
        await t.tap(find.text('PROMPTER'));
        await settle(t, 10);
        await shot(t, '${l}_${w.round()}_prompter');
        final lists = find.byType(Scrollable).hitTestable();
        for (var i = 0; i < 5; i++) {
          await t.drag(lists.first, const Offset(0, -560), warnIfMissed: false);
          await settle(t, 6);
          await shot(t, '${l}_${w.round()}_prompter_$i');
        }
        await t.tap(find.byIcon(Icons.language_rounded));
        await settle(t, 12);
        await shot(t, '${l}_${w.round()}_jazyk');
        await t.tap(find.text(lang == AppLang.cs ? 'English' : 'Čeština'));
        await settle(t, 12);
        expect(find.text(lang == AppLang.cs ? 'READ' : 'ČÍST'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 2));
      });
    }

    testWidgets('prehravace $l', (t) async {
      SharedPreferences.setMockInitialValues({'lang': l});
      await I18n.load();
      size(t, 932, 430);
      final seeds = (await t.runAsync(Store.loadSaved))!;
      Future<void> show(Widget w, String name, [int n = 40]) async {
        await t.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
        await settle(t, n);
        await shot(t, '${l}_$name');
      }

      for (var i = 0; i < seeds.length; i++) {
        await show(PlayerPage(config: seeds[i]), 'led_$i', 60);
      }
      await show(
          PlayerPage(config: seeds[0].copyWith(invert: true, worn: true, style: PanelStyle.ledSquare)), 'led_inv', 60);
      await show(PlayerPage(config: seeds[0].copyWith(color: kRainbow, toLeft: false)), 'led_duha', 60);
      final demo = Script.create(title: 'x', body: lang == AppLang.cs ? kDemoScript : kDemoScriptEn);
      const s = PrompterSettings(countdown: 0);
      await show(PrompterPlayerPage(script: demo, settings: s), 'cteni');
      await t.tapAt(const Offset(466, 200));
      await settle(t, 15);
      expect(find.text(lang == AppLang.cs ? 'PAUZA  ·  klepni pro pokračování' : 'PAUSED  ·  tap to continue'),
          findsOneWidget);
      await shot(t, '${l}_cteni_pauza');
      await show(PrompterPlayerPage(script: demo, settings: s.glassPreset()), 'cteni_sklo');
      // Rychle docteni: zastavi se na znacce, pak na konci.
      await show(PrompterPlayerPage(script: Script.create(body: 'a b c\n[PAUSE]\nd'), settings: s.copyWith(wpm: 320)),
          'pauza', 80);
      size(t, 430, 932);
      await show(const SavedPage(), 'ulozene');
      await show(ScriptEditorPage(script: demo, wpm: 140, onChanged: (_) {}), 'editor', 10);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
      expect(SignPanel, isNotNull);
    });
  }

  for (final p in [TargetPlatform.macOS, TargetPlatform.windows]) {
    for (final sz in const [Size(1280, 800), Size(1000, 612)]) {
      final lang = p == TargetPlatform.macOS ? 'cs' : 'en';
      final n = 'pc_${lang}_${sz.width.round()}';
      testWidgets('pocitac ${p.name} ${sz.width.round()}', (t) async {
        debugDefaultTargetPlatformOverride = p;
        try {
          SharedPreferences.setMockInitialValues({'lang': lang});
          await I18n.load();
          size(t, sz.width, sz.height);
          t.view.display.devicePixelRatio = 1;
          t.view.display.size = const Size(1920, 1080);
          addTearDown(t.view.display.reset);
          final mod = p == TargetPlatform.macOS ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
          Future<void> key(LogicalKeyboardKey k) async {
            await t.sendKeyDownEvent(mod);
            await t.sendKeyEvent(k);
            await t.sendKeyUpEvent(mod);
            await settle(t, 12);
          }

          await t.pumpWidget(const SlajdApp());
          await settle(t);
          await shot(t, '${n}_panel');
          await key(LogicalKeyboardKey.keyS);
          expect((await t.runAsync(Store.loadSaved))!.length, 6);
          await t.drag(
              find.byType(Slider).hitTestable().evaluate().isEmpty
                  ? find.byType(ListView).hitTestable().last
                  : find.byType(ListView).hitTestable().last,
              const Offset(0, -900));
          await settle(t, 100);
          await shot(t, '${n}_panel2');
          await key(LogicalKeyboardKey.enter);
          expect(find.byType(PlayerPage), findsOneWidget);
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await settle(t, 12);
          expect(find.byType(PlayerPage), findsNothing);

          await key(LogicalKeyboardKey.digit2);
          await shot(t, '${n}_prompter');
          await key(LogicalKeyboardKey.keyN);
          await t.enterText(find.byType(TextField).hitTestable().last, 'Ahoj svete');
          await settle(t, 12);
          expect((await t.runAsync(PrompterStore.loadScripts))!.first.body, 'Ahoj svete');
          await t.drag(find.byType(ListView).hitTestable().last, const Offset(0, -2000));
          await settle(t, 12);
          await shot(t, '${n}_prompter2');
          await key(LogicalKeyboardKey.enter);
          expect(find.byType(PrompterPlayerPage), findsOneWidget);
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await settle(t, 12);
          expect(find.byType(PrompterPlayerPage), findsNothing);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 5));
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }
}

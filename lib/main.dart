import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'root.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await I18n.load();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const SlajdApp());
}

class SlajdApp extends StatelessWidget {
  const SlajdApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kAmber,
      brightness: Brightness.dark,
    ).copyWith(
      primary: kAmber,
      onPrimary: Colors.black,
      surface: kBg,
      surfaceContainerHighest: kCard,
    );
    return MaterialApp(
      title: 'SLAJD',
      debugShowCheckedModeBanner: false,
      // Na pocitaci jde vodorovne seznamy tahnout i mysi.
      scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: kBg,
        fontFamily: kUiFont,
        sliderTheme: SliderThemeData(
          padding: isDesktop ? const EdgeInsets.fromLTRB(7, 6, 7, 12) : null,
          thumbShape: isDesktop ? const RoundSliderThumbShape(enabledThumbRadius: 7) : null,
          trackHeight: 3,
          activeTrackColor: kAmber,
          inactiveTrackColor: kLine,
          thumbColor: kAmber,
          overlayColor: const Color(0x22FFA21F),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Colors.black : const Color(0xFF8A8F99)),
          trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kAmber : kLine),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: kCard2,
          contentTextStyle: TextStyle(color: Colors.white, fontFamily: kUiFont),
          actionTextColor: kAmber,
        ),
      ),
      // Po zmene jazyka se cely obsah postavi znovu.
      home: ValueListenableBuilder<AppLang>(
        valueListenable: I18n.setting,
        builder: (_, __, ___) => RootPage(key: ValueKey(I18n.code)),
      ),
    );
  }
}

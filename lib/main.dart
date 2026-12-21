import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'root.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: kBg,
        fontFamily: kUiFont,
        sliderTheme: const SliderThemeData(
          trackHeight: 3,
          activeTrackColor: kAmber,
          inactiveTrackColor: kLine,
          thumbColor: kAmber,
          overlayColor: Color(0x22FFA21F),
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
      home: const RootPage(),
    );
  }
}

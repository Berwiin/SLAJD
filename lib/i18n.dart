import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Jazyk aplikace. Automaticky = podle jazyka systemu (cestina a slovenstina
/// dostanou cestinu, vsechno ostatni anglictinu).
enum AppLang { auto, cs, en }

class I18n {
  static const _kLang = 'lang';
  static final ValueNotifier<AppLang> setting = ValueNotifier(AppLang.auto);

  static bool get isEn {
    switch (setting.value) {
      case AppLang.cs:
        return false;
      case AppLang.en:
        return true;
      case AppLang.auto:
        final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
        return code != 'cs' && code != 'sk';
    }
  }

  static String get code => isEn ? 'en' : 'cs';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(_kLang);
    setting.value = AppLang.values.firstWhere((l) => l.name == v, orElse: () => AppLang.auto);
  }

  static Future<void> set(AppLang l) async {
    setting.value = l;
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLang, l.name);
  }
}

/// Preklad textu. Klicem je cesky text, {jmeno} se nahradi hodnotou z [args].
String tr(String cs, [Map<String, Object?>? args]) {
  var s = I18n.isEn ? (_en[cs] ?? cs) : cs;
  if (args != null) {
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  }
  return s;
}

/// Cesky pocet slov: 1 slovo, 2 az 4 slova, jinak slov.
String wordsLabel(int n) {
  if (I18n.isEn) return n == 1 ? '1 word' : '$n words';
  if (n == 1) return '1 slovo';
  if (n >= 2 && n <= 4) return '$n slova';
  return '$n slov';
}

const Map<String, String> _en = {
  // Obecne
  'SPUSTIT': 'START',
  'Spustit': 'Start',
  'LED panel': 'LED panel',
  'Uložit současný panel': 'Save the current panel',
  'Zatím nic. Panel uložíš tlačítkem Uložit nahoře.': 'Nothing yet. Save a panel with the Save button at the top.',
  'Celá obrazovka': 'Full screen',
  'Číslo linky': 'Route no.',
  'Texty': 'Scripts',
  'Vyber nebo přidej text vlevo.': 'Choose or add a script on the left.',
  'KLÁVESY PŘI ČTENÍ': 'KEYS WHILE READING',
  'Mezerník': 'Space',
  'pauza a pokračování': 'pause and resume',
  'posun textu': 'move the text',
  'rychlost': 'speed',
  'znovu od začátku': 'start over',
  'zrcadlení': 'mirroring',
  'konec': 'exit',
  'Monitor nebo notebook leží pod šikmým sklem teleprompteru. Sklo obraz zrcadlí, proto se text zobrazí obráceně a v odrazu se čte správně.':
      'The monitor or laptop lies under the angled teleprompter glass. The glass mirrors the picture, so the text is shown reversed and reads correctly in the reflection.',
  'ČÍST': 'READ',
  'Číst': 'Read',
  'Uložené': 'Saved',
  'Uložit': 'Save',
  'Uloženo do seznamu': 'Saved to the list',
  'ULOŽENÉ': 'SAVED',
  'Zatím nic. Ulož si text tlačítkem se záložkou vedle SPUSTIT.':
      'Nothing yet. Save a sign with the bookmark button next to START.',
  '(prázdné)': '(empty)',
  'NÁHLED': 'PREVIEW',
  'Jazyk': 'Language',
  'Automaticky': 'Automatic',
  'Podle jazyka systému': 'Follows the system language',

  // Panel
  'PÍSMO': 'FONT',
  'VZHLED': 'LOOK',
  'POHYB': 'MOTION',
  'OBRAZOVKA': 'SCREEN',
  'Text': 'Text',
  'Každý nový řádek je další zpráva. Čas a datum se samy aktualizují.':
      'Every new line is another message. Time and date update by themselves.',
  '{n} zprávy. Každý řádek je samostatná zpráva, v Pohybu si vyber Jízdu nebo Střídání.':
      '{n} messages. Each line is a separate message, choose Scroll or Rotate in Motion.',
  '{n} zpráv. Každý řádek je samostatná zpráva, v Pohybu si vyber Jízdu nebo Střídání.':
      '{n} messages. Each line is a separate message, choose Scroll or Rotate in Motion.',
  '+ čas': '+ time',
  '+ sekundy': '+ seconds',
  '+ datum': '+ date',
  '+ den': '+ day',
  'Pevně vlevo (číslo linky)': 'Fixed on the left (route number)',
  'nepovinné, třeba 22': 'optional, e.g. 22',
  'Pixely a LED': 'Pixels and LED',
  'Technická': 'Technical',
  'Styl': 'Style',
  'Barva': 'Colour',
  'Jas bodů': 'Dot brightness',
  'Výška panelu': 'Panel height',
  '{n} bodů': '{n} dots',
  'Rozestup písmen': 'Letter spacing',
  'Velká písmena': 'Capital letters',
  'Záře': 'Glow',
  'Světlo kolem bodů': 'Light around the dots',
  'Inverze': 'Invert',
  'Svítí pozadí, písmena jsou tmavá': 'Background lit, letters dark',
  'Opotřebený panel': 'Worn panel',
  'Pár mrtvých bodů a nestejný jas jako ve staré tramvaji': 'A few dead dots and uneven brightness like an old tram',
  'Zobrazení': 'Display',
  'Jízda': 'Scroll',
  'Střídání zpráv': 'Rotate messages',
  'Zprávy se ukazují jedna po druhé. Dlouhá zpráva, která se nevejde, jednou projede.':
      'Messages show one after another. A long message that does not fit scrolls through once.',
  'Text projíždí přes celý panel, víc zpráv jede za sebou.':
      'Text scrolls across the whole panel, several messages follow each other.',
  'Směr': 'Direction',
  '←  Doleva': '←  Left',
  'Doprava  →': 'Right  →',
  'Rychlost': 'Speed',
  'Doba zobrazení zprávy': 'Message display time',
  'Nájezd zprávy': 'Message entry',
  'Mezera před dalším průjezdem': 'Gap before the next pass',
  'Celá šířka': 'Full width',
  'Polovina': 'Half',
  'Krátká': 'Short',
  'Blikání': 'Blinking',
  'Ne': 'Off',
  'Pomalu': 'Slow',
  'Rychle': 'Fast',
  'Stát, když se vejde': 'Stay still if it fits',
  'Krátký text zůstane uprostřed': 'Short text stays in the centre',
  'Maximální jas': 'Maximum brightness',
  'Při přehrávání, pak se jas vrátí': 'While playing, then brightness returns',
  'Zrcadlit': 'Mirror',
  'Pro čtení v odrazu, třeba ve skle': 'For reading in a reflection, e.g. in glass',
  'RYCHLOST {n}': 'SPEED {n}',

  // Styly, prechody, barvy
  'Kulaté LED': 'Round LED',
  'Čtvercové LED': 'Square LED',
  'Překlápěcí body': 'Flip dots',
  'Hladký text': 'Smooth text',
  'Hned': 'Cut',
  'Zdola': 'From below',
  'Shora': 'From above',
  'Odkrytí': 'Wipe',
  'Oranžová': 'Orange',
  'Žlutá': 'Yellow',
  'Červená': 'Red',
  'Zelená': 'Green',
  'Tyrkysová': 'Turquoise',
  'Modrá': 'Blue',
  'Růžová': 'Pink',
  'Bílá': 'White',
  'Duha': 'Rainbow',
  'Vlastní': 'Custom',

  // Popisky pisem
  'Tramvaj': 'Tram',
  'Autobus, úzké': 'Bus, narrow',
  'Vysoké': 'Tall',
  'Terminál': 'Terminal',
  'Tučné 8 bit': 'Bold 8 bit',
  'Měkké pixely': 'Soft pixels',
  'Drobné': 'Tiny',
  'Body, hladký režim': 'Dots, smooth mode',
  'Mozaika': 'Mosaic',
  'Hranaté': 'Angular',
  'Displej': 'Display',
  'Široké': 'Wide',
  'Úzké': 'Narrow',
  'Panel': 'Panel',
  'Kód': 'Code',
  'Strojové': 'Typewriter',
  'Šablona': 'Stencil',
  'Systémové': 'System',
  'Nejčitelnější': 'Most readable',

  // Prompter
  'TEXTY': 'SCRIPTS',
  'ČTENÍ': 'READING',
  'SKLO A ZRCADLENÍ': 'GLASS AND MIRROR',
  'OVLÁDÁNÍ': 'CONTROLS',
  'Nový text': 'New script',
  'Vložit ze schránky': 'Paste from clipboard',
  'Ve schránce není žádný text': 'There is no text in the clipboard',
  'Vložen nový text ({n})': 'New script pasted ({n})',
  '{t} (kopie)': '{t} (copy)',
  'Smazáno: {t}': 'Deleted: {t}',
  'VRÁTIT': 'UNDO',
  'Duplikovat': 'Duplicate',
  'Smazat': 'Delete',
  'Upravit': 'Edit',
  'Přidej text tlačítkem + nebo ho vlož ze schránky.': 'Add a script with the + button or paste it from the clipboard.',
  'Zatím žádný text. Přidej nový tlačítkem + nebo vlož text ze schránky.':
      'No scripts yet. Add one with the + button or paste text from the clipboard.',
  'Klepnutí: pauza a pokračování.\nTažení prstem: ruční posun textu.\nDva prsty: velikost písma.\n'
          'Bluetooth ovladač nebo klávesnice: mezerník pauza, šipky nahoru a dolů posun, '
          'šipky vlevo a vpravo rychlost, R znovu od začátku, Esc konec.':
      'Tap: pause and resume.\nDrag with a finger: move the text by hand.\nTwo fingers: font size.\n'
          'Bluetooth remote or keyboard: space pauses, up and down arrows move, '
          'left and right arrows change speed, R starts over, Esc exits.',
  'Velikost písma': 'Font size',
  'Řádkování': 'Line spacing',
  'Okraje': 'Margins',
  'Zarovnání': 'Alignment',
  'Vlevo': 'Left',
  'Na střed': 'Centre',
  'Tučné': 'Bold',
  'Barvy': 'Colours',
  '{n} slov/min': '{n} words/min',
  'Běžná řeč je kolem 130 až 160 slov za minutu.': 'Normal speech is about 130 to 160 words per minute.',
  'Vybraný text potrvá asi {d}. Běžná řeč je kolem 130 až 160 slov za minutu.':
      'The selected script takes about {d}. Normal speech is about 130 to 160 words per minute.',
  'Odpočet před startem': 'Countdown before start',
  'Bez': 'None',
  'Čtecí linie a šipka': 'Reading line and arrow',
  'Ukazuje řádek, který právě čteš': 'Shows the line you are reading',
  'Poloha čtecí linie': 'Reading line position',
  '{n} % shora': '{n} % from top',
  'Čím blíž k horní hraně, tím blíž je pohled ke kameře.':
      'The closer to the top edge, the closer your eyes are to the camera.',
  'Ztmavit okolí': 'Dim the rest',
  'Řádky mimo čtecí linii jsou tlumené': 'Lines away from the reading line are dimmed',
  'Zastavit na [PAUZA]': 'Stop at [PAUSE]',
  'Text se sám zastaví na značce': 'The text stops by itself at the marker',
  'Čas a průběh': 'Time and progress',
  'Uplynulý a zbývající čas dole': 'Elapsed and remaining time at the bottom',
  'Opakovat dokola': 'Loop',
  'U profesionálního teleprompteru leží telefon displejem nahoru pod šikmým sklem. '
          'Sklo text odráží a zrcadlově ho otočí, proto se musí zobrazit obráceně, aby se v odrazu četl správně. '
          'Černé pozadí se ve skle neodráží, takže kamera vidí skrz a ty vidíš jen písmena.':
      'In a professional teleprompter the phone lies screen up under an angled glass. '
          'The glass reflects the text and mirrors it, so it has to be shown reversed to read correctly in the reflection. '
          'A black background does not reflect, so the camera sees through and you only see the letters.',
  'Zrcadlení': 'Mirroring',
  'Běžné sklo potřebuje Vodorovně. Když je text v odrazu vzhůru nohama, zvol Svisle. '
          'Otočit jen obrátí obraz o 180 stupňů bez zrcadlení, hodí se pro čtení přímo z displeje.':
      'A normal glass needs Horizontal. If the text is upside down in the reflection, choose Vertical. '
          'Rotate just turns the picture 180 degrees without mirroring, useful for reading straight from the screen.',
  'Nastaveno pro sklo: zrcadlení, černé pozadí, linie a maximální jas':
      'Set for glass: mirroring, black background, reading line and maximum brightness',
  'NASTAVIT PRO SKLO': 'SET UP FOR GLASS',
  'Orientace': 'Orientation',
  'Na šířku': 'Landscape',
  'Na výšku': 'Portrait',
  'Ve skle je pak text lépe vidět': 'The text is easier to see in the glass',
  'Bez názvu': 'Untitled',
  'Ukázka': 'Example',
  'Vodorovně': 'Horizontal',
  'Svisle': 'Vertical',
  'Otočit': 'Rotate',
  'Bílá na černé': 'White on black',
  'Žlutá na černé': 'Yellow on black',
  'Jantarová': 'Amber',
  'Černá na bílé': 'Black on white',

  // Editor
  'TEXT': 'SCRIPT',
  'Název': 'Title',
  'nepovinný': 'optional',
  'asi {d} při {w} sl/min': 'about {d} at {w} wpm',
  'Sem napiš nebo vlož text, který budeš číst.\n\n[poznámky piš do hranatých závorek]\n[PAUZA] text zastaví':
      'Type or paste the text you will read.\n\n[write notes in square brackets]\n[PAUSE] stops the text',
  '[poznámka]': '[note]',
  'Aa velká/malá': 'Aa upper/lower',
  'Vymazat vše': 'Clear all',
  'Nejdřív označ část textu': 'Select part of the text first',
  'Vymazat celý text?': 'Clear the whole script?',
  'Text se smaže. Vrátit to půjde jen gestem zpět na klávesnici.':
      'The text will be deleted. Only the undo gesture on the keyboard can bring it back.',
  'ZRUŠIT': 'CANCEL',
  'VYMAZAT': 'CLEAR',

  // Prehravac prompteru
  'Zrcadlení: {m}': 'Mirroring: {m}',
  'KONEC  ·  klepni pro start znovu': 'END  ·  tap to start again',
  'PAUZA  ·  klepni pro pokračování': 'PAUSED  ·  tap to continue',
  '{n} SL/MIN': '{n} WPM',
  '■ PAUZA ■': '■ PAUSE ■',
  '■ KONEC ■': '■ END ■',
  'ZBÝVÁ': 'LEFT',
};

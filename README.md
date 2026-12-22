# SLAJD

[English below](#english)

Jezdící text přes celou obrazovku jako LED panel v tramvaji, a k tomu teleprompter.

## Instalace

Všechno je v Releases:

* `SLAJD.dmg`: Mac, přetáhni do Aplikací. První spuštění povol v Nastavení systému > Soukromí a zabezpečení > Přesto otevřít
* `SLAJD-Setup.exe`: Windows 10 a 11. Když se ozve SmartScreen: Více informací > Přesto spustit
* `SLAJD.apk`: Android
* `SLAJD.ipa`: iPhone, přes SideStore nebo FlareStore

Aplikace je česky i anglicky. Jazyk se řídí systémem, nebo ho přepneš ikonou zeměkoule nahoře.

## Sestavení

V Terminálu:

```
cd ~/Desktop/slajd && bash build_ipa.sh
```

Při prvním spuštění se samo zavolá `setup.sh` (vytvoří složku ios, nastaví Info.plist, ikonu a stáhne balíčky). IPA pak najdeš v `build/ipa/SLAJD.ipa` a nainstaluješ přes SideStore nebo FlareStore.

Ostatní systémy: `bash ci/macos.sh`, `bash ci/android.sh`, `bash ci/windows.sh`, výsledek je ve složce `dist`.

## PANEL

* Styly: kulaté LED, čtvercové LED, překlápěcí body a hladký text
* Pixelová a technická písma s českou diakritikou
* Víc zpráv najednou: každý řádek je jedna zpráva
* Zobrazení Jízda (zprávy jedou za sebou) nebo Střídání (zpráva stojí a pak přijede další zdola, shora nebo se odkryje)
* Čas, sekundy, datum a den v týdnu přímo v textu: `{čas}`, `{čas:s}`, `{datum}`, `{den}`
* Symboly jako šipky, hvězda, srdce, nota a výstraha
* Pevný text vlevo (číslo linky)
* Barvy včetně duhy a vlastního odstínu, jas bodů, inverze, opotřebený panel s mrtvými body
* Směr, rychlost, mezera, blikání, zrcadlení, maximální jas
* Seznam uložených panelů

Při přehrávání: klepnutí ukáže ovládání, dvojklep pauza, tah dolů zavře. Bluetooth klávesnice: mezerník pauza, šipky rychlost, Esc konec.

## PROMPTER

* Seznam textů, editor, vložení ze schránky, počet slov a odhad délky
* Rychlost ve slovech za minutu, takže tempo nezávisí na velikosti písma
* `[poznámka]` v hranatých závorkách se ukáže jinou barvou a nepočítá se
* `[PAUZA]` text na tom místě sám zastaví
* Čtecí linie se šipkou, nastavitelná poloha, ztmavení okolí, odpočet před startem
* Zrcadlení pro teleprompter se sklem: Vodorovně, Svisle nebo Otočit; tlačítko Nastavit pro sklo
* Písmo, velikost, řádkování, okraje, zarovnání, tučné, velká písmena, barevná schémata
* Na šířku i na výšku, maximální jas, displej nezhasne
* Uplynulý a zbývající čas a průběh dole

Při čtení: klepnutí pauza, tažení posun, dva prsty velikost písma. Bluetooth ovladač nebo klávesnice: mezerník pauza, šipky nahoru a dolů posun, vlevo a vpravo rychlost, R od začátku, M zrcadlení, Esc konec.

### Teleprompter se sklem

Telefon leží displejem nahoru pod šikmým sklem, kamera kouká skrz sklo. Sklo obraz zrcadlí, proto zapni zrcadlení Vodorovně (nebo tlačítko Nastavit pro sklo). Když je text v odrazu vzhůru nohama, zvol Svisle. Černé pozadí se ve skle neodráží, takže je vidět jen text.

Písma jsou z Google Fonts pod licencí SIL Open Font License (assets/fonts/OFL.txt).

## Mac a Windows

Na počítači má aplikace vlastní rozložení na šířku: vlevo seznam, uprostřed náhled a text, vpravo nastavení. Zkratky (na Macu Cmd, na Windows Ctrl):

* `Cmd/Ctrl + Enter` spustit na celou obrazovku, `Esc` zpět
* `Cmd/Ctrl + S` uložit panel, `Cmd/Ctrl + N` nový text
* `Cmd/Ctrl + 1` a `2` přepnout Panel a Prompter

## English

Full screen scrolling text that looks like a tram LED panel, plus a teleprompter.

**Install:** everything is in Releases. `SLAJD.dmg` for Mac (allow the first launch in System Settings > Privacy & Security > Open Anyway), `SLAJD-Setup.exe` for Windows, `SLAJD.apk` for Android, `SLAJD.ipa` for iPhone with SideStore or FlareStore. **Build:** `build_ipa.sh` for iPhone, scripts in `ci/` for the rest. The app follows the system language (Czech or English), or tap the globe icon to switch.

* **PANEL:** round or square LED, flip dots or smooth text, pixel and technical fonts, several messages (one per line) that scroll or rotate, live `{time}`, `{time:s}`, `{date}` and `{day}`, a fixed route number, colours, inversion, worn panel look, blinking, mirroring
* **PROMPTER:** script list and editor, speed in words per minute, `[notes]` in another colour, `[PAUSE]` stops the text, reading line, countdown, Bluetooth remote or keyboard
* **Teleprompter glass:** tap SET UP FOR GLASS. The text is mirrored, so it reads correctly in the reflection. If it is upside down, choose Vertical.

**Mac and Windows** have their own wide layout: list on the left, preview and text in the middle, settings on the right. Cmd/Ctrl + Enter starts full screen, Esc returns, Cmd/Ctrl + S saves a panel, Cmd/Ctrl + N adds a script, Cmd/Ctrl + 1 and 2 switch modes.

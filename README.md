# SLAJD

[English below](#english)

Jezdící text přes celou obrazovku iPhonu jako LED panel v tramvaji, a k tomu teleprompter.

## Instalace

Hotová `SLAJD.ipa` je v Releases, nainstaluješ ji přes SideStore nebo FlareStore.

Aplikace je česky i anglicky. Jazyk se řídí iPhonem, nebo ho přepneš ikonou zeměkoule nahoře.

## Sestavení

V Terminálu:

```
cd ~/Desktop/slajd && bash build_ipa.sh
```

Při prvním spuštění se samo zavolá `setup.sh` (vytvoří složku ios, nastaví Info.plist, ikonu a stáhne balíčky). IPA pak najdeš v `build/ipa/SLAJD.ipa` a nainstaluješ přes SideStore nebo FlareStore.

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

## English

Full screen scrolling text for iPhone that looks like a tram LED panel, plus a teleprompter.

**Install:** get `SLAJD.ipa` from Releases and install it with SideStore or FlareStore. **Build:** run `bash build_ipa.sh` on a Mac with Flutter and Xcode. The app follows the iPhone language (Czech or English), or tap the globe icon to switch.

* **PANEL:** round or square LED, flip dots or smooth text, pixel and technical fonts, several messages (one per line) that scroll or rotate, live `{time}`, `{time:s}`, `{date}` and `{day}`, a fixed route number, colours, inversion, worn panel look, blinking, mirroring
* **PROMPTER:** script list and editor, speed in words per minute, `[notes]` in another colour, `[PAUSE]` stops the text, reading line, countdown, Bluetooth remote or keyboard
* **Teleprompter glass:** tap SET UP FOR GLASS. The text is mirrored, so it reads correctly in the reflection. If it is upside down, choose Vertical.

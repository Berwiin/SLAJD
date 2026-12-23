<div align="center">

# SLAJD

**Tvůj text na tramvajovém LED panelu přes celou obrazovku. A k tomu teleprompter.**
Pro iPhone, Android, Mac a Windows.

<img src="img/demo.gif" width="660" alt="Text jede přes LED panel">

### [Stáhnout](https://github.com/Berwiin/SLAJD/releases/latest) &nbsp;|&nbsp; [English](../README.md) &nbsp;|&nbsp; [Podpořit](https://ko-fi.com/martinfilip)

</div>

## Instalace

Všechno je v **[Releases](https://github.com/Berwiin/SLAJD/releases/latest)**:

* `SLAJD.dmg`: Mac, přetáhni do Aplikací. První spuštění povol v Nastavení systému > Soukromí a zabezpečení > Přesto otevřít
* `SLAJD-Setup.exe`: Windows 10 a 11. Když se ozve SmartScreen: Více informací > Přesto spustit
* `SLAJD.apk`: Android
* `SLAJD.ipa`: iPhone, přes SideStore nebo FlareStore

Aplikace je česky i anglicky. Jazyk se řídí systémem, nebo ho přepneš ikonou zeměkoule nahoře.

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

## Mac a Windows

Na počítači má aplikace vlastní rozložení na šířku: vlevo seznam, uprostřed náhled a text, vpravo nastavení. Zkratky (na Macu Cmd, na Windows Ctrl):

* `Cmd/Ctrl + Enter` spustit na celou obrazovku, `Esc` zpět
* `Cmd/Ctrl + S` uložit panel, `Cmd/Ctrl + N` nový text
* `Cmd/Ctrl + 1` a `2` přepnout Panel a Prompter

## Podpoř projekt

SLAJD je zadarmo, bez reklam a bez účtu. Udělal ti radost nebo ušetřil práci? Kafe potěší. Naskenuj kód, nebo klepni na banner.

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="img/kofi.svg" width="760" alt="Podpoř projekt na Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center"><b><a href="https://ko-fi.com/martinfilip">☕ Klepni na QR kód nebo sem: ko-fi.com/martinfilip</a></b></p>

## Sestavení

V Terminálu:

```
cd ~/Desktop/slajd && bash build_ipa.sh
```

Při prvním spuštění se samo zavolá `setup.sh` (vytvoří složku ios, nastaví Info.plist, ikonu a stáhne balíčky). IPA pak najdeš v `build/ipa/SLAJD.ipa` a nainstaluješ přes SideStore nebo FlareStore.

Ostatní systémy: `bash ci/macos.sh`, `bash ci/android.sh`, `bash ci/windows.sh`, výsledek je ve složce `dist`.

Písma jsou z Google Fonts pod licencí SIL Open Font License (assets/fonts/OFL.txt).

---

<h3 align="center"><a href="https://github.com/Berwiin/SLAJD">⭐ Pomůže i hvězdička na GitHubu</a></h3>

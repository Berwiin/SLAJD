<div align="center">

# SLAJD

**Your text on a tram LED panel, across the whole screen. And a teleprompter.**
For iPhone, Android, Mac and Windows.

<img src="docs/img/demo.gif" width="660" alt="Text scrolling across an LED panel">

### [Download](https://github.com/Berwiin/SLAJD/releases/latest) &nbsp;|&nbsp; [Česky](docs/NAVOD.md) &nbsp;|&nbsp; [Support](https://ko-fi.com/martinfilip)

</div>

## Panel

![Four panel styles](docs/img/styles.jpg)

Round or square LEDs, flip dots like on old trams, or smooth text. Pixel and technical fonts, all with Czech accents.

| | |
|---|---|
| **Messages** | every line is one message, they scroll in a row or take turns |
| **Live text** | `{time}`, `{time:s}`, `{date}` and `{day}` update by themselves |
| **Route number** | stays on the left while the text moves next to it |
| **Look** | 8 colours, rainbow or your own, brightness, glow, inversion, worn panel with dead dots |
| **Motion** | left or right, speed, gap, blinking, mirroring |

## Teleprompter

![Reading normally and mirrored for glass](docs/img/glass.jpg)

Speed is set in words per minute, so your pace stays the same with any font size. `[Notes]` have another colour, `[PAUSE]` stops the text. Reading line, countdown, elapsed and remaining time, Bluetooth remote or keyboard.

**With glass:** tap *Set up for glass*. The text is mirrored and reads correctly in the reflection. If it is upside down, choose *Vertical*.

## Made for the computer too

<table><tr><td width="50%">

**Panel**

![Panel on a Mac](docs/img/mac-panel.png)

</td><td>

**Teleprompter**

![Teleprompter on a Mac](docs/img/mac-prompter.png)

</td></tr></table>

| Mac | Windows | |
|---|---|---|
| Cmd + Enter | Ctrl + Enter | start on the full screen, Esc returns |
| Cmd + S | Ctrl + S | save the panel |
| Cmd + N | Ctrl + N | new script |
| Cmd + 1, 2 | Ctrl + 1, 2 | Panel, Prompter |

## How to get it

Everything is in **[Releases](https://github.com/Berwiin/SLAJD/releases/latest)**.

| File | System | First start |
|---|---|---|
| `SLAJD.dmg` | Mac, Apple and Intel | drag to Applications, then System Settings > Privacy & Security > Open Anyway |
| `SLAJD-Setup.exe` | Windows 10 and 11 | More info > Run anyway |
| `SLAJD.apk` | Android | allow installing from this source |
| `SLAJD.ipa` | iPhone, iOS 15+ | install with SideStore or FlareStore |

The apps are not signed with a paid certificate, that is why the system asks. English and Czech, the app follows your system or you switch it with the globe icon.

## Support

SLAJD is free, without ads and without an account.

<p align="center"><a href="https://ko-fi.com/martinfilip"><img src="docs/img/kofi.svg" width="760" alt="This project runs on coffee. Support it on Ko-fi, ko-fi.com/martinfilip"></a></p>

<p align="center"><b><a href="https://ko-fi.com/martinfilip">☕ Tap the QR code or click here: ko-fi.com/martinfilip</a></b></p>

<details>
<summary><b>For developers</b></summary>

Flutter. Results are in `dist`, the iPhone build is in `build/ipa`.

```
bash build_ipa.sh     # iPhone, needs a Mac with Xcode
bash ci/macos.sh      # SLAJD.dmg
bash ci/android.sh    # SLAJD.apk
bash ci/windows.sh    # SLAJD-Setup.exe, in Git Bash on Windows
```

*Actions, Release SLAJD, Run workflow* builds all four and puts them into Releases.

</details>

Fonts come from Google Fonts under the [SIL Open Font License](assets/fonts/OFL.txt).

---

<h3 align="center"><a href="https://github.com/Berwiin/SLAJD">⭐ A star on GitHub helps too</a></h3>

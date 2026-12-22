#!/bin/bash
# SLAJD.apk (podepsane ladicim klicem, jde rovnou nainstalovat).
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d android ] || flutter create --platforms=android --org cz.m --project-name slajd .
R=android/app/src/main
cp native/android/MainActivity.kt "$(find $R/kotlin -name MainActivity.kt)"
perl -pi -e 's/android:label="[^"]*"/android:label="SLAJD"/' $R/AndroidManifest.xml
cp -R assets/icon/android/mipmap-* $R/res/
mkdir -p $R/res/mipmap-anydpi-v26
cat > $R/res/mipmap-anydpi-v26/ic_launcher.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_bg" />
    <foreground android:drawable="@android:color/transparent" />
</adaptive-icon>
XML
flutter pub get
flutter build apk --release || { sleep 30; flutter build apk --release; }
mkdir -p dist && cp build/app/outputs/flutter-apk/app-release.apk dist/SLAJD.apk

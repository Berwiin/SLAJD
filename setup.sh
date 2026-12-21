#!/bin/bash
# Pripravi iOS projekt: vygeneruje slozku ios/, nastavi Info.plist,
# ikonu a stahne balicky. Spousti se samo z build_ipa.sh, kdyz chybi ios/.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter neni nainstalovany. Nainstaluj ho:  brew install --cask flutter"
  exit 1
fi

echo "==> Generuji slozku ios"
if [ ! -d ios ]; then
  flutter create --platforms=ios --org cz.m --project-name slajd .
fi
if [ -f test/widget_test.dart ] && grep -q "MyApp" test/widget_test.dart; then
  rm test/widget_test.dart
fi

echo "==> AppDelegate (jas a zhasinani displeje)"
if grep -q "FlutterImplicitEngineDelegate" ios/Runner/AppDelegate.swift 2>/dev/null \
   || [ -f ios/Runner/SceneDelegate.swift ]; then
  cp native/ios/AppDelegate.implicit.swift ios/Runner/AppDelegate.swift
else
  cp native/ios/AppDelegate.classic.swift ios/Runner/AppDelegate.swift
fi

PLIST=ios/Runner/Info.plist
PB=/usr/libexec/PlistBuddy
setp() { $PB -c "Delete :$1" "$PLIST" >/dev/null 2>&1 || true; $PB -c "Add :$1 $2 $3" "$PLIST"; }

echo "==> Nastavuji Info.plist"
setp CFBundleDisplayName string SLAJD
setp CFBundleName string SLAJD
setp UIUserInterfaceStyle string Dark
setp UIStatusBarStyle string UIStatusBarStyleLightContent
setp UIViewControllerBasedStatusBarAppearance bool true
setp UIRequiresFullScreen bool true
setp ITSAppUsesNonExemptEncryption bool false
for KEY in UISupportedInterfaceOrientations "UISupportedInterfaceOrientations~ipad"; do
  $PB -c "Delete :$KEY" "$PLIST" >/dev/null 2>&1 || true
  $PB -c "Add :$KEY array" "$PLIST"
  $PB -c "Add :$KEY:0 string UIInterfaceOrientationPortrait" "$PLIST"
  $PB -c "Add :$KEY:1 string UIInterfaceOrientationLandscapeLeft" "$PLIST"
  $PB -c "Add :$KEY:2 string UIInterfaceOrientationLandscapeRight" "$PLIST"
done

echo "==> Minimalni iOS 15"
sed -i '' -E 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9]+\.[0-9]+;/IPHONEOS_DEPLOYMENT_TARGET = 15.0;/g' ios/Runner.xcodeproj/project.pbxproj

echo "==> Ikona aplikace"
ICONSET=ios/Runner/Assets.xcassets/AppIcon.appiconset
if [ -d "$ICONSET" ] && [ -f assets/icon/icon_1024.png ]; then
  for f in "$ICONSET"/*.png; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/ {print $2}')
    sips -z "$w" "$w" assets/icon/icon_1024.png --out "$f" >/dev/null
  done
fi

echo "==> Stahuji balicky"
flutter pub get
flutter build ios --config-only --no-codesign || true
if [ -f ios/Podfile ]; then
  sed -i '' -E "s/^#? *platform :ios, '[0-9.]+'/platform :ios, '15.0'/" ios/Podfile
fi

echo ""
echo "Hotovo. Ted spust:  bash build_ipa.sh"

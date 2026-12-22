#!/bin/bash
# SLAJD.dmg pro macOS (Apple i Intel). Bezi na Macu.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d macos ] || flutter create --platforms=macos --org cz.m --project-name slajd .
perl -pi -e 's/^PRODUCT_NAME = .*/PRODUCT_NAME = SLAJD/; s/^PRODUCT_BUNDLE_IDENTIFIER = .*/PRODUCT_BUNDLE_IDENTIFIER = cz.m.slajd/' macos/Runner/Configs/AppInfo.xcconfig
cp native/macos/MainFlutterWindow.swift macos/Runner/MainFlutterWindow.swift
cp assets/icon/macos/*.png macos/Runner/Assets.xcassets/AppIcon.appiconset/
PB=/usr/libexec/PlistBuddy; PLIST=macos/Runner/Info.plist
$PB -c "Delete :CFBundleLocalizations" $PLIST 2>/dev/null || true
$PB -c "Add :CFBundleLocalizations array" -c "Add :CFBundleLocalizations:0 string en" -c "Add :CFBundleLocalizations:1 string cs" $PLIST
flutter pub get
flutter build macos --release
APP=build/macos/Build/Products/Release/SLAJD.app
codesign --verify --deep --strict "$APP"
python3 -m venv build/dmgenv && build/dmgenv/bin/pip -q install dmgbuild
mkdir -p dist && rm -f dist/SLAJD.dmg
build/dmgenv/bin/dmgbuild -s ci/dmg.py -D app="$APP" SLAJD dist/SLAJD.dmg

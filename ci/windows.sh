#!/bin/bash
# SLAJD-Setup.exe pro Windows 10 a 11. Bezi v Git Bash na Windows.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d windows ] || flutter create --platforms=windows --org cz.m --project-name slajd .
perl -pi -e 's/set\(BINARY_NAME "[^"]*"\)/set(BINARY_NAME "SLAJD")/' windows/CMakeLists.txt
perl -pi -e 's/L"slajd"/L"SLAJD"/; s/Win32Window::Size size\(\d+, \d+\)/Win32Window::Size size(1280, 820)/' windows/runner/main.cpp
perl -pi -e 's/"slajd"/"SLAJD"/g; s/slajd\.exe/SLAJD.exe/g' windows/runner/Runner.rc
cp assets/icon/app_icon.ico windows/runner/resources/app_icon.ico
cp native/windows/slajd_screen.h windows/runner/
F=windows/runner/flutter_window.cpp
grep -q slajd_screen $F || perl -pi -e 's/^#include "flutter_window.h"/#include "flutter_window.h"\n#include "slajd_screen.h"/; s/^(\s*RegisterPlugins\(.*\);)/$1\n  SetupSlajdScreen(flutter_controller_->engine()->messenger(), GetHandle());/' $F
grep -q SetupSlajdScreen $F
flutter pub get
flutter build windows --release
OUT=build/windows/x64/runner/Release
# Knihovny Visual C++, at se nemusi instalovat zvlast.
for D in msvcp140 vcruntime140 vcruntime140_1; do cp "/c/Windows/System32/$D.dll" $OUT/; done
ISCC="/c/Program Files (x86)/Inno Setup 6/ISCC.exe"
[ -f "$ISCC" ] || choco install innosetup -y --no-progress
VER=$(grep -m1 '^version:' pubspec.yaml | sed -E 's/version: *([0-9.]+).*/\1/')
mkdir -p dist
MSYS_NO_PATHCONV=1 "$ISCC" "/DSlajdVersion=$VER" ci/windows.iss

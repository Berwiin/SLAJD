#!/bin/bash
# Sestavi nepodepsanou IPA pro SideStore (SideStore ji podepise sam).
set -euo pipefail
cd "$(dirname "$0")"

# Prvni spusteni: nejdriv pripravit slozku ios.
if [ ! -d ios ]; then
  bash setup.sh
fi

# Kod aplikace (bundle ID).
APP_ID=cz.m.slajd
PBX=ios/Runner.xcodeproj/project.pbxproj
perl -pi -e '
  if (/PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);/) {
    my $v = $1; $v =~ s/"//g;
    my $new = $v =~ /\.RunnerTests$/ ? "'"$APP_ID"'.RunnerTests" : "'"$APP_ID"'";
    s/PRODUCT_BUNDLE_IDENTIFIER = [^;]+;/PRODUCT_BUNDLE_IDENTIFIER = $new;/;
  }
' "$PBX"

flutter pub get
flutter build ios --release --no-codesign --split-debug-info=build/debug-info

rm -rf build/ipa
mkdir -p build/ipa/Payload
cp -R build/ios/iphoneos/Runner.app build/ipa/Payload/
(cd build/ipa && zip -qry SLAJD.ipa Payload)

echo ""
echo "IPA je tady: $(pwd)/build/ipa/SLAJD.ipa"
echo "Posli si ji do iPhonu (AirDrop nebo iCloud) a otevri v SideStore."

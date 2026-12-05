#!/bin/zsh
# Sign (Developer ID, hardened runtime), notarize and staple EZScoring.app, and
# wrap it in a notarized DMG:  dist/EZScoring-<version>.dmg
# Run from the project folder; it runs 'make app' first.
# Notarization uses the keychain profile PixProNotary.
set -e
cd "${0:A:h}"

SIGN_ID="4208ABA3EC12F24C1F09C7BB624EFF68B44259DB"
PROFILE="PixProNotary"
APP="EZScoring.app"

make app >/dev/null
VERSION=$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")
DMG="dist/EZScoring-${VERSION}.dmg"
mkdir -p dist

echo "==> signing EZScoring $VERSION"
codesign --force --timestamp --options runtime --sign "$SIGN_ID" "$APP/Contents/Resources/ezscoring"
codesign --force --timestamp --options runtime --sign "$SIGN_ID" "$APP"
codesign --verify --deep --strict "$APP"

echo "==> notarizing the app"
rm -f dist/EZScoring_notarize.zip
ditto -c -k --keepParent "$APP" dist/EZScoring_notarize.zip
xcrun notarytool submit dist/EZScoring_notarize.zip --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"

echo "==> building the disk image"
rm -rf dist/dmg "$DMG"
mkdir -p dist/dmg
cp -R "$APP" dist/dmg/
ln -s /Applications dist/dmg/Applications
diskutil image create from dist/dmg --volumeName EZScoring --format UDZO "$DMG" >/dev/null
rm -rf dist/dmg dist/EZScoring_notarize.zip

echo "==> signing and notarizing the disk image"
codesign --force --timestamp --sign "$SIGN_ID" "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$DMG"

echo "==> results"
echo "    dmg:     $DMG ($(du -h "$DMG" | cut -f1))"
echo "    sha256:  $(shasum -a 256 "$DMG" | cut -d' ' -f1)"
echo "    stapled: app $(xcrun stapler validate "$APP" >/dev/null 2>&1 && echo YES || echo no), dmg $(xcrun stapler validate "$DMG" >/dev/null 2>&1 && echo YES || echo no)"
spctl -a -t open --context context:primary-signature -v "$DMG" 2>&1 | sed 's/^/    gatekeeper: /'

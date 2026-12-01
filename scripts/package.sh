#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="build/Mac Input Mapper.app"
VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print MacInputMapperReleaseLabel' "$APP/Contents/Info.plist")}"
if [[ ! "$VERSION" =~ ^[0-9]+[.][0-9]+[.][0-9]+(-rc[.][0-9]+)?$ ]]; then
    echo "Expected a numeric version or a release candidate" >&2
    exit 1
fi
PLIST="$APP/Contents/Info.plist"
LABEL="$(/usr/libexec/PlistBuddy -c 'Print MacInputMapperReleaseLabel' "$PLIST" 2>/dev/null || /usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$PLIST")"
if [[ "$LABEL" != "$VERSION" ]]; then
    echo "Archive version must match the app version: $LABEL" >&2
    exit 1
fi
NAME="MacInputMapper-$VERSION.zip"
mkdir -p build/dist
TMP="$(mktemp -d "${TMPDIR:-/tmp}/mim-package.XXXXXX")"
trap 'if [[ -d "$TMP" ]]; then /usr/bin/find "$TMP" -depth -delete; fi' EXIT
codesign --verify --deep --strict "$APP"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    ditto --norsrc -c -k --keepParent "$APP" "$TMP/notarization.zip"
    xcrun notarytool submit "$TMP/notarization.zip" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$APP"
    xcrun stapler validate "$APP"
fi
if [[ "$VERSION" != *-rc.* && "${ALLOW_UNNOTARIZED_PACKAGE:-0}" != 1 ]]; then
    xcrun stapler validate "$APP"
    spctl --assess --type execute "$APP"
fi
ditto --norsrc -c -k --keepParent "$APP" "$TMP/$NAME"
unzip -Z1 "$TMP/$NAME" > "$TMP/contents"
if grep -Eq '(^|/)(__MACOSX(/|$)|[.]_[^/]*)' "$TMP/contents"; then
    echo "Unexpected AppleDouble entries" >&2
    exit 1
fi
ditto --norsrc -x -k "$TMP/$NAME" "$TMP/extracted"
codesign --verify --deep --strict "$TMP/extracted/Mac Input Mapper.app"
mv "$TMP/$NAME" "build/dist/$NAME"
(cd build/dist && shasum -a 256 "$NAME" > "$NAME.sha256")

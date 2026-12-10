#!/usr/bin/env bash
# Monta build/dist/MacInputMapper-<versão>.dmg a partir de "build/Mac Input Mapper.app".
# Só ferramentas do macOS (hdiutil, codesign). Rode depois de ./scripts/build-app.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
APP="build/Mac Input Mapper.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print MacInputMapperReleaseLabel' "$APP/Contents/Info.plist")"
NAME="MacInputMapper-$VERSION.dmg"
mkdir -p build/dist
TMP="$(mktemp -d "${TMPDIR:-/tmp}/mim-dmg.XXXXXX")"
MOUNT=""
cleanup() {
    if [[ -n "$MOUNT" ]]; then hdiutil detach "$MOUNT" -quiet || true; fi
    /usr/bin/find "$TMP" -depth -delete
}
trap cleanup EXIT

codesign --verify --deep --strict "$APP"
mkdir "$TMP/stage"
ditto --norsrc "$APP" "$TMP/stage/Mac Input Mapper.app"
ln -s /Applications "$TMP/stage/Applications"
hdiutil create -quiet -volname "Mac Input Mapper" -srcfolder "$TMP/stage" \
    -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$TMP/$NAME"

# Confere a cópia de dentro do DMG, como o usuário vai abrir.
MOUNT="$TMP/mount"
mkdir "$MOUNT"
hdiutil attach "$TMP/$NAME" -readonly -nobrowse -mountpoint "$MOUNT" -quiet
codesign --verify --deep --strict "$MOUNT/Mac Input Mapper.app"
[[ -L "$MOUNT/Applications" ]]
hdiutil detach "$MOUNT" -quiet
MOUNT=""

mv "$TMP/$NAME" "build/dist/$NAME"
(cd build/dist && shasum -a 256 "$NAME" > "$NAME.sha256")
echo "Pronto: build/dist/$NAME"

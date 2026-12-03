#!/bin/bash
# Compila e monta "build/Mac Input Mapper.app", com o Helper dentro.
#
#   ./scripts/build-app.sh             compila para este Mac
#   swift test                         roda os testes (não fazem parte deste script)
#
# Variáveis opcionais:
#   UNIVERSAL=1                 binário único para Apple Silicon e Intel
#   SIGN_IDENTITY="Meu Cert"    assina com um certificado seu; sem isso a assinatura é ad-hoc
set -euo pipefail
cd "$(dirname "$0")/.."

# O app e o Helper precisam ter a mesma versão: o app troca um Helper de outro build.
plist_value() { /usr/libexec/PlistBuddy -c "Print $1" "$2"; }
for plist in Resources/Info.plist Resources/Helper-Info.plist; do
    plutil -lint "$plist" >/dev/null
done
for key in CFBundleShortVersionString CFBundleVersion; do
    if [[ "$(plist_value "$key" Resources/Info.plist)" != "$(plist_value "$key" Resources/Helper-Info.plist)" ]]; then
        echo "Erro: $key diferente entre Resources/Info.plist e Resources/Helper-Info.plist." >&2
        exit 1
    fi
done

BUILD_FLAGS=(-c release)
swift build "${BUILD_FLAGS[@]}"
BIN="$(swift build "${BUILD_FLAGS[@]}" --show-bin-path)"
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    mkdir -p build/universal
    for arch in arm64 x86_64; do
        swift build "${BUILD_FLAGS[@]}" --triple "$arch-apple-macosx13.0"
        ARCH_BIN="$(swift build "${BUILD_FLAGS[@]}" --triple "$arch-apple-macosx13.0" --show-bin-path)"
        mkdir -p "build/universal/$arch"
        # Alguns SwiftPM usam o mesmo diretório para os dois --triple. Preserve cada
        # resultado antes da próxima compilação, para o lipo não ler dois arquivos Intel.
        for executable in MacInputMapper MacInputMapperHelper; do
            cp "$ARCH_BIN/$executable" "build/universal/$arch/$executable"
            lipo "build/universal/$arch/$executable" -verify_arch "$arch"
        done
    done
    for executable in MacInputMapper MacInputMapperHelper; do
        lipo -create "build/universal/arm64/$executable" "build/universal/x86_64/$executable" -output "build/universal/$executable"
        for arch in arm64 x86_64; do
            lipo "build/universal/$executable" -verify_arch "$arch"
        done
    done
    BIN="build/universal"
fi

APP="build/Mac Input Mapper.app"
HELPER="$APP/Contents/Library/LoginItems/Mac Input Mapper Helper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$HELPER/Contents/MacOS" "$HELPER/Contents/Resources"

# Ícone: gera o .icns a partir do PNG de 1024 px.
ICONSET="build/AppIcon.iconset"
HELPER_ICONSET="build/HelperIcon.iconset"
rm -rf "$ICONSET" "$HELPER_ICONSET"
mkdir -p "$ICONSET" "$HELPER_ICONSET"
for size in 16 32 128 256 512; do
    sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
    if [[ "$size" -le 128 ]]; then
        cp "$ICONSET/icon_${size}x${size}.png" "$ICONSET/icon_${size}x${size}@2x.png" "$HELPER_ICONSET/"
    fi
done
iconutil -c icns "$ICONSET" -o build/AppIcon.icns
iconutil -c icns "$HELPER_ICONSET" -o build/HelperIcon.icns

cp "$BIN/MacInputMapper" "$APP/Contents/MacOS/MacInputMapper"
cp REBIND-LICENSE.txt "$APP/Contents/Resources/"
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$BIN/MacInputMapperHelper" "$HELPER/Contents/MacOS/MacInputMapperHelper"
cp Resources/Helper-Info.plist "$HELPER/Contents/Info.plist"
cp build/HelperIcon.icns "$HELPER/Contents/Resources/AppIcon.icns"

strip -x "$APP/Contents/MacOS/MacInputMapper" "$HELPER/Contents/MacOS/MacInputMapperHelper" 2>/dev/null || true

# Assina de dentro para fora: primeiro o Helper, depois o app.
SIGN="${SIGN_IDENTITY:--}"
if [[ "$SIGN" == "-" ]]; then
    codesign --force --options runtime --sign "$SIGN" "$HELPER"
    codesign --force --options runtime --sign "$SIGN" "$APP"
else
    codesign --force --timestamp --options runtime --sign "$SIGN" "$HELPER"
    codesign --force --timestamp --options runtime --sign "$SIGN" "$APP"
fi
codesign --verify --deep --strict "$APP"

echo "Pronto: $APP ($(du -sh "$APP" | cut -f1))"
